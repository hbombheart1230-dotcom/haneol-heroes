class_name PilsalVineView
extends Node2D
## 묵포공 '덩굴 그리기' 그림 (12-23, PilsalVineAnswer): 흐린 밑그림 한 줄이 그어짐 → 걸은 마디에 젖은 먹이 차올라 짙은 풀빛으로 마르고 잎·덩굴손이 돋음
## → 다 이으면 줄기가 땅에서 들려 꿈틀대고 → 묵포공에게 채찍처럼 날아가 앞뒤로 세 바퀴 휘감아 죈다. 못 이으면 누렇게 시듦.
## 모두 코드로 긋는 붓 획 (BrushRibbons, 층마다 그리기 한 번). 보라·금·빨강 없음 (도토리 예고 원만 적 예고 그대로).

const ACORN := preload("res://assets/vfx/enemy/mukpo_hero/acorn.png")
const PAPER := Color(0.95, 0.92, 0.8)
const CHAR := Color(0.07, 0.08, 0.06)
const WET := Color(0.02, 0.035, 0.03)
const DRY := Color(0.07, 0.2, 0.08)
const SHEEN := Color(0.32, 0.5, 0.2)
const WITHER := Color(0.36, 0.29, 0.17)
const SKETCH_SEC := 0.55
const LEAF_EVERY := 3
const COILS := 3.0
const COIL := Vector2(84.0, 26.0)  ## 감는 반지름 (옆, 앞뒤로 눌림)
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
var _boss: WeakRef
var _top: Node2D
var _brush := BrushRibbons.new()
var _live := PackedVector2Array()  # 살아난 뒤 마디 자리
var _front := PackedFloat32Array()  # 1 = 몸 앞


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
	_end = 0.35 if won else 0.5  # 기꺾 글이 뜨기 전에 걷는다


func _process(delta: float) -> void:
	_t += delta
	for d in _drops.duplicate():
		d["t"] += delta
		if d["t"] >= float(d["secs"]) + 0.2:
			_drops.erase(d)
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0:
			queue_free()
			return
	if _t >= _wake_at:
		_move_live()
	queue_redraw()
	_top.queue_redraw()


func _fade() -> float:
	return 1.0 if _end < 0.0 else clampf(_end / 0.35, 0.0, 1.0)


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
	for d in _drops:
		var k := clampf(float(d["t"]) / float(d["secs"]), 0.0, 1.0)
		if k < 1.0:
			TelegraphPaint.circle(self, d["at"], a.data.acorn_px, k, k > 0.85, true, true, 1.7, false)


## 흐린 밑그림: 한지빛 번진 획 위에 끊기는 숯 선. 아직 안 찬 데로 밝은 빛이 한 번씩 훑고 지나가 그을 길을 보인다.
func _sketch() -> void:
	var f := _fade() if _end >= 0.0 else 1.0
	var n := cells.size()
	var shown := n * (1.0 - pow(1.0 - clampf(_t / SKETCH_SEC, 0.0, 1.0), 2.0))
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
			lit = maxf(lit, 0.8 * (1.0 - smoothstep(60.0, 190.0, cells[i].distance_to(p.global_position))))  # 발 앞 몇 마디는 밝게
		var full := _born[i] < INF
		glow.append((44.0 if full else 34.0 + 10.0 * lit) * _press(i) * on)
		c1.append(Color(PAPER, (0.62 if full else 0.3 + 0.45 * lit) * f))
		ink.append(8.0 * on * clampf(0.75 + 0.6 * sin(i * 1.9) + 0.4 * sin(i * 0.7), 0.0, 1.0))
		c2.append(Color(CHAR, 0.0 if full else 0.6 * f))
	_brush.ribbon(cells, glow, c1)
	_brush.ribbon(cells, ink, c2)


## 찬 줄기 + 잎·덩굴손. side: -1 = 다, 0 = 몸 뒤 마디만, 1 = 몸 앞 마디만.
func _stem(at: PackedVector2Array, side: float) -> void:
	var f := _fade()
	var n := at.size()
	if n < 2:
		return
	var wilt := 1.0 - f if _end >= 0.0 and not _won else 0.0
	var live := side >= 0.0
	var edge := PackedFloat32Array()
	var body := PackedFloat32Array()
	var shine := PackedFloat32Array()
	var ce := PackedColorArray()
	var cb := PackedColorArray()
	var cs := PackedColorArray()
	for i in n:
		var age := _t - _born[i] if _born[i] < INF else -1.0
		var here := age >= 0.0 and (not live or is_equal_approx(_front[i], side))
		var grow := _back(age / 0.22) if here else 0.0
		var w := 30.0 * _press(i) * grow * (1.0 - 0.5 * wilt) * (1.15 if live else 1.0)
		var dry := smoothstep(0.12, 0.6, age)
		edge.append(w + (6.0 if here and live else 0.0))
		body.append(w)
		shine.append(w * 0.24 * dry)
		ce.append(Color(PAPER, 0.75 * f))
		cb.append(Color(WET.lerp(DRY, dry).lerp(WITHER, wilt), f))
		cs.append(Color(SHEEN.lerp(WITHER, wilt), 0.75 * f))
	if live:
		_brush.ribbon(at, edge, ce)
	_brush.ribbon(at, body, cb)
	_brush.ribbon(at, shine, cs)
	for i in range(2, n - 1, LEAF_EVERY):
		if _born[i] == INF or (live and not is_equal_approx(_front[i], side)):
			continue
		var age := _t - _born[i]
		var dir := (at[i + 1] - at[i - 1]).normalized()
		var s := 1.0 if (i / LEAF_EVERY) % 2 == 0 else -1.0
		var sway := 0.1 * sin(_t * 3.0 + i) + (0.35 * sin(_t * 21.0 + i * 2.0) if live else 0.0)
		VineSprouts.tendril(_brush, at[i], dir.rotated(-0.8 * s + sway), -s, 34.0, clampf((age - 0.1) / 0.4, 0.0, 1.0) * f, Color(DRY.lerp(WITHER, wilt), f))
		var big := 0.8 + 0.35 * absf(sin(i * 2.7))
		VineSprouts.leaf(_brush, at[i] + dir.orthogonal() * s * 6.0, dir.rotated(1.05 * s + sway), 50.0 * big * (1.0 - 0.4 * wilt), _back((age - 0.14) / 0.3) if age > 0.14 else 0.0, f)


## 살아난 뒤 마디 자리: 먼저 줄기를 따라 들썩임이 달리고, 이어 끝부터 묵포공에게 날아가 앞뒤로 휘감고 마지막에 죈다.
func _move_live() -> void:
	var e := _boss.get_ref() as Enemy if _boss else null
	if e == null:
		_live = cells.duplicate()
		return
	var n := cells.size()
	_live.resize(n)
	_front.resize(n)
	var k0 := clampf((_t - _wake_at) / maxf(_wake_sec, 0.01), 0.0, 1.0)
	var k1 := clampf((_t - _wake_at - _wake_sec) / maxf(_bind_sec, 0.01), 0.0, 1.0)
	var tight := lerpf(1.18, 0.86, _back((k1 - 0.78) / 0.22)) if k1 > 0.78 else 1.18
	if _won and _end >= 0.0:
		tight += 0.5 * (1.0 - _fade())  # 풀려 흩어짐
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
		_live[i] = ground.lerp(ring, fly) + side * 70.0 * sin(PI * fly) * (1.0 - u)
		_front[i] = 1.0 if (fly > 0.02 and fly < 0.9) or (fly >= 0.9 and sin(ang) > -0.1) else 0.0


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
