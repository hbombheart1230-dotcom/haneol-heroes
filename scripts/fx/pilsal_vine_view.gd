class_name PilsalVineView
extends Node2D
## 묵포공 '덩굴 그리기' 그림 (12-23, PilsalVineAnswer): 흐린 밑그림 한 줄이 그어짐 → 걸은 마디에 젖은 먹이 차올라 짙은 풀빛으로 마르고 잎·덩굴손이 돋음
## → 다 이으면 줄기가 땅에서 들려 꿈틀대고 → 묵포공에게 채찍처럼 날아가 앞뒤로 세 바퀴 휘감아 죈다. 기꺾 내내 묶인 채 버둥대다
## 풀릴 때 묵포공이 떨쳐 내며 줄기가 끊기고 잎이 흩어진다. 못 이으면 누렇게 시듦.
## 모두 코드로 긋는 붓 (줄기·덩굴손 BrushRibbons, 잎 VineSprouts 메시 — 층마다 그리기 두 번). 보라·금·빨강 없음 (도토리 예고 원만 적 예고 그대로).

const ACORN := preload("res://assets/vfx/enemy/mukpo_hero/acorn.png")
const PAPER := Color(0.95, 0.92, 0.8)
const CHAR := Color(0.07, 0.08, 0.06)
const WET := Color(0.01, 0.015, 0.015)
const DRY := Color(0.035, 0.1, 0.055)
const STRAND := Color(0.08, 0.19, 0.095)  ## 줄기를 감고 도는 가는 가닥
const SHEEN := Color(0.3, 0.46, 0.2)
const WITHER := Color(0.36, 0.29, 0.17)
const SKETCH_SEC := 0.4
const SCATTER_SEC := 0.6
const HELD_MAX := 5.0  ## 기꺾이 안 열렸거나 끝을 놓쳐도 이만큼 뒤엔 걷힌다
const LEAF_EVERY := 5
const LEAF_PX := 76.0
const COILS := 3.0
const COIL := Vector2(80.0, 26.0)  ## 감는 반지름 (옆, 앞뒤로 눌림)
const COIL_H := Vector2(6.0, 150.0)  ## 감는 높이 (발 → 어깨)

var a: PilsalVineAnswer
var cells := PackedVector2Array()
var _born := PackedFloat32Array()  # 마디가 찬 때 (INF = 아직)
var _drops: Array[Dictionary] = []
var _t := 0.0
var _wake_at := INF
var _wake_sec := 0.35
var _bind_sec := 0.75
var _end := -1.0
var _won := false
var _held := -1.0  # 묶어 둔 시간 (0 이상 = 기꺾 동안 묶는 중)
var _burst := 0.0  # 떨쳐 낸 정도 0~1
var _boss: WeakRef
var _top: Node2D
var _brush := BrushRibbons.new()
var _live := PackedVector2Array()  # 살아난 뒤 마디 자리
var _front := PackedFloat32Array()  # 1 = 몸 앞
var _leaves: Array[MultiMeshInstance2D] = []  # 바닥(몸 뒤) · 몸 앞
var _outlines: MultiMeshInstance2D

var _vel := PackedVector2Array()  # 묶인 마디의 출렁임
var _kicks := -1
var _dt := 0.0
const STRUGGLE := 0.62  ## 묶인 채 몸을 뒤트는 사이 (초)


static func make(ans: PilsalVineAnswer) -> PilsalVineView:
	var host := ans.boss.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var v := PilsalVineView.new()
	v.a = ans
	v.cells = ans.cells
	v._born.resize(ans.cells.size())
	v._born.fill(INF)
	v._boss = weakref(ans.boss)
	host.add_child(v)
	host.move_child(v, 0)  # 몸 아래: 선 영웅이 늘 보이게, 휘감을 때 등 뒤로 도는 줄기도
	v.global_position = Vector2.ZERO
	return v


func _ready() -> void:
	_top = Node2D.new()
	_top.z_as_relative = false
	_top.z_index = 17  # 어둠·범위 고리 위
	_top.draw.connect(_draw_top)
	var n := maxi(cells.size() / LEAF_EVERY, 1)
	_outlines = VineSprouts.leaves(self, VineSprouts.outline_mesh(), n)
	_leaves = [VineSprouts.leaves(self, VineSprouts.leaf_mesh(), n), VineSprouts.leaves(_top, VineSprouts.leaf_mesh(), n)]
	add_child(_top)


func ink(i: int) -> void:
	_born[i] = _t


func acorn(at: Vector2, secs: float, from: Vector2) -> void:
	_drops.append({"at": at, "secs": secs, "t": 0.0, "from": from})


func wake(wake_sec: float, bind_sec: float) -> void:
	_wake_at = _t
	_wake_sec = wake_sec
	_bind_sec = bind_sec
	_drops.clear()
	for i in _born.size():
		if _born[i] == INF:  # 남은 몇 마디는 저절로 이어진다
			_born[i] = _t


func finish(won: bool) -> void:
	_won = won
	if won:
		_held = 0.0  # 기꺾이 끝날 때까지 묶어 둔다 (메인 12-23 "내가 묶었다")
	else:
		_end = 0.5


func _process(delta: float) -> void:
	_dt = minf(delta, 0.025)
	_t += delta
	for d in _drops.duplicate():
		d["t"] += delta
		if d["t"] >= float(d["secs"]) + 0.2:
			_drops.erase(d)
	if _held >= 0.0:
		_held += delta
		var e := _boss.get_ref() as Enemy if _boss else null
		if e == null or _held > HELD_MAX or (_held > 0.25 and not BossBreak.broken(e)):
			_held = -1.0
			_end = SCATTER_SEC
			_shed(e)
	if _end >= 0.0:
		_end -= delta
		_burst = clampf(1.0 - _end / SCATTER_SEC, 0.0, 1.0) if _won else 0.0
		if _end < 0.0:
			queue_free()
			return
	if _t >= _wake_at:
		_move_live()
	_grow_leaves()
	queue_redraw()
	_top.queue_redraw()


func _fade() -> float:
	if _won:
		return 1.0 - _burst * _burst
	return 1.0 if _end < 0.0 else clampf(_end / 0.35, 0.0, 1.0)


## 떨쳐 냄: 뜯기는 소리와 흔들림.
func _shed(e: Enemy) -> void:
	var fb := Feedback.instance
	if fb and e:
		fb.play(&"mat_brush", 0.0, 0.75)
		fb.add_trauma(0.25)


func _hero() -> Node2D:
	return MetaRef.valid(a.boss.target) as Node2D if a and is_instance_valid(a.boss) else null


static func _back(k: float) -> float:
	var u := clampf(k, 0.0, 1.0) - 1.0
	return 1.0 + 2.7 * u * u * u + 1.7 * u * u


## 붓 눌림: 굽이마다 굵어졌다 가늘어지고 두 끝은 뾰족하게.
func _press(i: int) -> float:
	var n := cells.size() - 1
	return (0.78 + 0.22 * sin(i * 0.43) + 0.1 * sin(i * 1.31)) * smoothstep(-0.5, 3.0, minf(i, n - i))


## 바닥 층.
func _draw() -> void:
	_brush.clear()
	if _t >= _wake_at:
		_stem(_live, 0.0)
	else:
		_sketch()
		_stem(cells, -1.0)
	_brush.flush(self)
	_ends()
	for d in _drops:
		var k := clampf(float(d["t"]) / float(d["secs"]), 0.0, 1.0)
		if k < 1.0:
			TelegraphPaint.circle(self, d["at"], a.data.acorn_px, k, k > 0.85, true, true, 1.7, false)


## 밑그림이 그어진 마디 수 (가까운 끝부터 먼 끝으로).
func _shown() -> float:
	return cells.size() * (1.0 - pow(1.0 - clampf(_t / SKETCH_SEC, 0.0, 1.0), 2.0))


## 흐린 밑그림: 한지빛 번진 획 위에 굵기가 흔들리는 숯 선 (잎도 둘레만). 아직 안 찬 데로 짙은 붓기운이 한 번씩 훑고 지나가 그을 길을 보인다.
func _sketch() -> void:
	var f := _fade() if _end >= 0.0 else 1.0
	var n := cells.size()
	var shown := _shown()
	var run := fposmod(_t * 46.0, n + 26.0) - 6.0
	var p := _hero()
	var glow := PackedFloat32Array()
	var ink := PackedFloat32Array()
	var c1 := PackedColorArray()
	var c2 := PackedColorArray()
	for i in n:
		var on := clampf(shown - i, 0.0, 1.0)
		var lit := maxf(1.0 - absf(i - run) / 6.0, 0.0)
		if p:
			lit = maxf(lit, 0.8 * (1.0 - smoothstep(60.0, 190.0, cells[i].distance_to(p.global_position))))  # 발 앞 몇 마디는 또렷하게
		lit = maxf(lit, 1.0 - (_t - 0.6) / 0.8)  # 처음엔 온 줄이 또렷하게
		lit = clampf(lit, 0.0, 1.0)
		var full := _born[i] < INF
		glow.append((34.0 if full else 30.0 + 12.0 * lit) * _press(i) * on)
		c1.append(Color(PAPER, (0.5 if full else 0.42 + 0.35 * lit) * f))
		ink.append((9.0 + 5.0 * lit) * on * (0.8 + 0.35 * sin(i * 1.9) + 0.2 * sin(i * 0.7)))
		c2.append(Color(CHAR, 0.0 if full else (0.58 + 0.3 * lit) * f))
	_brush.ribbon(cells, glow, c1)
	_brush.ribbon(cells, ink, c2)


## 찬 줄기 + 감는 가닥 + 덩굴손. side: -1 = 다, 0 = 몸 뒤 마디만, 1 = 몸 앞 마디만.
func _stem(at: PackedVector2Array, side: float) -> void:
	var f := _fade()
	var n := at.size()
	if n < 2:
		return
	var wilt := _wilt()
	var live := side >= 0.0
	var twist := PackedVector2Array()
	var shine_at := PackedVector2Array()
	var edge := PackedFloat32Array()
	var body := PackedFloat32Array()
	var strand := PackedFloat32Array()
	var shine := PackedFloat32Array()
	var ce := PackedColorArray()
	var cb := PackedColorArray()
	var ct := PackedColorArray()
	var cs := PackedColorArray()
	for i in n:
		var age := _t - _born[i] if _born[i] < INF else -1.0
		var here := age >= 0.0 and (not live or is_equal_approx(_front[i], side))
		var w := 22.0 * _press(i) * (_back(age / 0.22) if here else 0.0) * (1.0 - 0.5 * wilt) * (1.15 if live else 1.0)
		var dry := smoothstep(0.12, 0.6, age)
		var across := (at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)]).orthogonal().normalized()
		twist.append(at[i] + across * w * 0.36 * sin(i * 0.8))
		shine_at.append(at[i] - across * w * 0.18)
		edge.append(w + (6.0 if here and live else 0.0))
		body.append(w)
		strand.append(w * 0.32 * dry)
		shine.append(w * 0.18 * dry)
		ce.append(Color(PAPER, 0.7 * f))
		cb.append(Color(WET.lerp(DRY, dry).lerp(WITHER, wilt), f))
		ct.append(Color(STRAND.lerp(WITHER, wilt), f))
		cs.append(Color(SHEEN.lerp(WITHER, wilt), 0.7 * f))
	if live:
		_brush.ribbon(at, edge, ce)
	else:
		VineSprouts.shade(_brush, at, body, f)
	_brush.ribbon(at, body, cb)
	_brush.ribbon(shine_at, shine, cs)
	_brush.ribbon(twist, strand, ct)
	for k in n / LEAF_EVERY:
		var i := _leaf_cell(k)
		if i < 2 or _born[i - 1] == INF or (live and not is_equal_approx(_front[i], side)):
			continue
		var s := 1.0 if k % 2 == 0 else -1.0
		var dir := (at[i] - at[i - 2]).normalized().rotated(-0.8 * s + _sway(k))
		VineSprouts.tendril(_brush, at[i - 1], dir, -s, 40.0, clampf((_t - _born[i - 1] - 0.1) / 0.4, 0.0, 1.0) * f, Color(DRY.lerp(WITHER, wilt), f))


func _wilt() -> float:
	return 1.0 - _fade() if _end >= 0.0 and not _won else 0.0


func _leaf_cell(k: int) -> int:
	return mini(k * LEAF_EVERY + 3, cells.size() - 2)


func _sway(k: int) -> float:
	return 0.07 * sin(_t * 2.6 + k * 1.7) + (0.3 * sin(_t * 21.0 + k * 2.0) if _t >= _wake_at and _held < 0.0 and not _won else 0.0)


## 잎: 밑그림 땐 둘레만, 줄기가 차면 톡 돋고, 휘감는 동안 몸 앞·뒤 층으로 나뉜다.
func _grow_leaves() -> void:
	var live := _t >= _wake_at
	var at := _live if live else cells
	var f := _fade()
	var wilt := _wilt()
	for k in _outlines.multimesh.instance_count:
		var i := _leaf_cell(k)
		var s := 1.0 if k % 2 == 0 else -1.0
		var dir := (at[i + 1] - at[i - 1]).normalized()
		var root := at[i] + dir.orthogonal() * s * 5.0
		var out := dir.rotated(1.05 * s + _sway(k))
		var px := LEAF_PX * (0.8 + 0.3 * absf(sin(k * 2.7))) * (0.72 if live else 1.0)
		var full := _born[i] < INF
		VineSprouts.put(_outlines, k, root, out, px, 0.0 if full or live else clampf(_shown() - i, 0.0, 1.0) * f)
		var age := _t - _born[i] - 0.14 if full else -1.0
		var grow := _back(age / 0.3) * (1.0 - 0.35 * wilt) if age > 0.0 else 0.0
		var front := live and _front[i] > 0.5
		if _burst > 0.0:  # 끊긴 줄기에서 잎이 흩날려 떨어진다
			var away := Vector2.from_angle(k * 2.4)
			root += away * 190.0 * ease(_burst, 0.45) + Vector2(0.0, -70.0 * _burst + 210.0 * _burst * _burst)
			out = out.rotated(_burst * (5.0 if k % 2 == 0 else -4.0))
			px *= 1.35
		VineSprouts.put(_leaves[0], k, root, out, 0.0 if front else px * grow, f * (1.0 - 0.5 * wilt))
		VineSprouts.put(_leaves[1], k, root, out, px * grow if front else 0.0, f)


## 살아난 뒤 마디 자리: 먼저 줄기를 따라 들썩임이 달리고, 이어 끝부터 묵포공에게 날아가 앞뒤로 휘감고 마지막에 죈다.
func _move_live() -> void:
	var e := _boss.get_ref() as Enemy if _boss else null
	var n := cells.size()
	_front.resize(n)
	if e == null:
		if _live.is_empty():
			_live = cells.duplicate()
		return  # 묶인 채 쓰러짐: 그 자리에서 흩어진다
	_live.resize(n)
	var k0 := clampf((_t - _wake_at) / maxf(_wake_sec, 0.01), 0.0, 1.0)
	var k1 := clampf((_t - _wake_at - _wake_sec) / maxf(_bind_sec, 0.01), 0.0, 1.0)
	var tight := lerpf(1.18, 0.86, _back((k1 - 0.78) / 0.22)) if k1 > 0.78 else 1.18
	if _held >= 0.0:
		_struggle(n)
	tight += 1.5 * ease(_burst, 0.4)  # 떨쳐 냄
	for i in n:
		var u := float(i) / n
		var ground := cells[i]
		var side := (cells[mini(i + 1, n - 1)] - cells[maxi(i - 1, 0)]).orthogonal().normalized()
		var hop := sin(PI * clampf(k0 * 1.7 - u * 0.7, 0.0, 1.0))
		ground += Vector2(0, -26.0 * hop) + side * 11.0 * sin(u * 26.0 - _t * 24.0) * k0
		var ang := TAU * COILS * u + 0.6
		var h := lerpf(COIL_H.x, COIL_H.y, u)
		var ring := e.global_position + Vector2(cos(ang) * COIL.x, sin(ang) * COIL.y) * tight * (1.0 - 0.18 * u) + Vector2(0, -h)
		var fly := smoothstep(0.0, 1.0, (k1 - u * 0.42) / 0.36)
		var to := ground.lerp(ring, fly) + side * 70.0 * sin(PI * fly) * (1.0 - u)
		_live[i] = to if _held < 0.0 else _spring(i, to, u)
		_front[i] = 1.0 if (fly > 0.02 and fly < 0.9) or (fly >= 0.9 and sin(ang) > -0.1) else 0.0


## 묶인 채 버둥댐: STRUGGLE초마다 몸을 좌우로 뒤틀면 줄기가 채이고, 마디마다 제 용수철로 출렁이다 잦아든다 (끝으로 갈수록 느슨해 늦게 따라온다).
func _struggle(n: int) -> void:
	_vel.resize(n)
	if int(_held / STRUGGLE) == _kicks:
		return
	_kicks = int(_held / STRUGGLE)
	var way := Vector2(1.0 if _kicks % 2 == 0 else -1.0, -0.35)
	for i in n:
		_vel[i] += way * lerpf(120.0, 420.0, float(i) / n)


func _spring(i: int, to: Vector2, u: float) -> Vector2:
	var k := lerpf(620.0, 170.0, u)
	_vel[i] += ((to - _live[i]) * k - _vel[i] * 2.0 * sqrt(k) * 0.2) * _dt
	return _live[i] + _vel[i] * _dt


## 두 끝의 붓끝 자국: 한지빛 번짐 위에 먹 한 점, 아직 안 그은 끝만 숨쉰다 — 어디서 시작할지.
func _ends() -> void:
	if _t >= _wake_at or _end >= 0.0 or cells.size() < 2:
		return
	for i: int in [0, cells.size() - 1]:
		if _born[i] < INF:
			continue
		var pulse := 0.9 + 0.12 * sin(_t * TAU * 1.6)
		var pop := _back(_t / 0.25)
		InkPaint.wash(self, cells[i], 62.0 * pulse * pop, Color(PAPER, 0.8))
		var way := (cells[i + 1] - cells[i]) if i == 0 else (cells[i - 1] - cells[i])
		InkPaint.stamp(self, InkPaint.DOT, cells[i], way.angle(), Vector2(50.0, 40.0) * pulse * pop, Color(WET, 0.95))
		InkPaint.along(self, InkPaint.STROKE, cells[i], cells[i] + way.normalized() * 74.0 * pop, 24.0, Color(WET, 0.85))


## 위 층: 그을 데 화살 · 떨어지는 도토리 · 몸 앞으로 도는 줄기.
func _draw_top() -> void:
	if _t >= _wake_at:
		_brush.clear()
		_stem(_live, 1.0)
		_brush.flush(_top)
		return
	_arrow()
	for d in _drops:
		var k := clampf(float(d["t"]) / float(d["secs"]), 0.0, 1.0)
		if k < 1.0:
			_top.draw_set_transform(PilsalLobView.arc(d["from"], d["at"], 190.0, k), float(d["t"]) * 9.0, Vector2.ONE)
			_top.draw_texture_rect(ACORN, Rect2(-24, -24, 48, 48), false)
			_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 선에서 떨어져 있으면 가장 가까운 안 찬 마디 위에 화살 (처음엔 가까운 끝).
func _arrow() -> void:
	var p := _hero()
	if p == null or cells.is_empty() or _end >= 0.0:
		return
	var best := 0 if a.filled == 0 else -1
	if a.filled > 0:
		for i in cells.size():
			if _born[i] == INF and (best < 0 or p.global_position.distance_squared_to(cells[i]) < p.global_position.distance_squared_to(cells[best])):
				best = i
	if best < 0 or p.global_position.distance_to(cells[best]) < a.data.vine_width * 1.5:
		return
	var m := AnswerMark.DEFAULT
	var pulse := 0.8 + 0.2 * sin(_t * TAU * 2.6)
	var at := cells[best] + Vector2(0, -58.0 - 12.0 * pulse)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, PI * 0.5, Vector2.ONE * m.near_arrow * 1.2, Color(0.02, 0.03, 0.02, 0.8))
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, PI * 0.5, Vector2.ONE * m.near_arrow, Color(m.color, pulse))
