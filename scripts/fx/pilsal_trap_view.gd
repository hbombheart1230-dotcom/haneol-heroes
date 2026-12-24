class_name PilsalTrapView
extends Node2D
## 이만주 필살 답 그림 (PilsalTrapAnswer, 12-24 새로 — 사용자 "이만주 덫도 후져"): 눈밭에 숨은 큰 쇠덫 셋(SteelTrap). 톱니가 눈 위로 드러나고
## 말뚝까지 사슬이 누워 있다. 눈을 밟고 서면 쇠가 떨며 밝아지고, 이만주가 뛰어들면 철컥 — 두 턱이 솟아 진짜 정강이 뼈를 물고 눈과 쇳불이 튀고
## 사슬이 팽팽해진다. 기꺾이 끝날 때까지 버둥댈 때마다 몸이 휘청하고 사슬이 떤다 (PilsalLassoBody의 휘청을 같이 씀).
## 화면은 노리는 이만주와 물린 자리가 들어오게 조금 기울인다 (Feedback.look, 판정은 그대로). 멀면 가장 가까운 덫으로 가는 옅은 붓 길.

const HELD_MAX := 6.0
const LOOK := 0.65  # 기울이는 몫 · 가장 많이(px)
const LOOK_MAX := Vector2(120, 230)
const LINKS := preload("res://data/fx/trap_chain_links.tres")
const STAKE := Vector2(1.0, -0.5)  # 말뚝 자리 (덫에서, chain_px의 몫)
const SOLE := 17.0  # 발목 뼈에서 발바닥까지 (px)
const JERK := 0.62  # 버둥대는 사이 (초)

var a: PilsalTrapAnswer
var d: HuntTrapData
var _t := 0.0
var _snap: Array[float] = []  # 다물리기 시작한 때 (INF = 열림)
var _lit := PackedFloat32Array()  # 덫마다 밝기
var _traps: Array[SteelTrap] = []
var _chains: Array[ChainLinks] = []
var _stakes := PackedVector2Array()
var _legs: LassoLegs
var _jerk := 0.0
var _flash := 0.0
var _was := -1
var _end := -1.0
var _held := -1.0
var _bit := -1
var _foot := Vector2.ZERO  # 물린 발 자리
var _boss: WeakRef
var _brush := BrushRibbons.new()
var _guides: Node2D


static func make(run: PilsalTrapAnswer) -> PilsalTrapView:
	var host := run.boss.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var v := PilsalTrapView.new()
	v.a = run
	v.d = run.d
	v._boss = weakref(run.boss)
	for x in run.traps:
		v._snap.append(INF)
		v._lit.append(0.0)
	host.add_child(v)
	host.move_child(v, 0)
	v.global_position = Vector2.ZERO
	return v


func _ready() -> void:
	show_behind_parent = false
	for i in a.traps.size():
		var at: Vector2 = a.traps[i]["at"]
		var side := 1.0 if at.x >= a.home.x else -1.0  # 말뚝은 이만주에게서 먼 쪽
		_stakes.append(at + Vector2(STAKE.x * side, STAKE.y) * d.chain_px)
		var c := ChainLinks.make(self, LINKS, Color(0, 0, 0.02, LINKS.shadow_alpha), Vector2(1, 5))
		c.show_behind_parent = false
		_lie(c, _stakes[i], at, side)
		_chains.append(c)
	for i in a.traps.size():
		var t := SteelTrap.make(self, d.jaw_px, d.lure, i * 3 + 1)
		t.position = a.traps[i]["at"]
		_traps.append(t)
		move_child(_chains[i], -1)  # 사슬은 제 눈밭 위
	_guides = Node2D.new()
	_guides.draw.connect(_draw_guides)
	add_child(_guides)


## 땅에 느슨하게 누운 사슬.
func _lie(c: ChainLinks, from: Vector2, to: Vector2, side: float) -> void:
	c.begin_fly(from, to)
	var n := LINKS.points
	var to_ring := to + (from - to).normalized() * d.jaw_px * 1.5
	var perp := (to - from).orthogonal().normalized() * side
	for i in n:
		var u := float(i) / (n - 1)
		c.a.points[i] = from.lerp(to_ring, u) + perp * 17.0 * sin(u * TAU)
	c._fill(1.0)


## 뛰었다: 노리던 획이 한 번 번쩍한다.
func go() -> void:
	_flash = 1.0


func bite(i: int, way: Vector2) -> void:
	_snap[i] = _t
	_bit = i
	_foot = a.traps[i]["at"]
	_jerk = JERK * 1.4
	var e := _boss.get_ref() as Enemy
	if e:
		_legs = LassoLegs.new(e)
		_legs.refresh()
		PilsalLassoBody.start(e)
	var t := _traps[i]
	t.pull_out()
	t.position = _leg_at()
	t.heat(0.0, _t)
	t.snap_burst(way, true)
	_chains[i].begin_fly(_stakes[i], t.position)
	_chains[i].a.reset(_stakes[i], t.position, LINKS.points)
	_chains[i].begin_bite(t.position)
	if Feedback.instance:
		Feedback.instance.play(&"mat_blade", 0.0, 0.62)


## 도약이 떨어졌다: 지나온 길 한 획과 내려찍은 자리 (덫을 밟았으면 그 자리는 덫이 그린다).
func landed(from: Vector2, to: Vector2, trapped: bool) -> void:
	LeapTrail.play(get_parent(), from, to)
	if not trapped:
		IceSpikes.burst(get_parent(), to, d.leap_r * 0.75, (to - from).normalized())


func finish(won: bool) -> void:
	if won and _bit >= 0:
		_held = 0.0
	else:
		_end = 0.5


func _process(delta: float) -> void:
	if _boss.get_ref() == null:  # 답 도중 대장이 지워지면 (지워진 대장의 target을 읽지 않게)
		queue_free()
		return
	_t += delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	var on := a.lit() if _end < 0.0 and _held < 0.0 else -1
	for i in _lit.size():
		_lit[i] = move_toward(_lit[i], 1.0 if i == on else 0.0, delta * (16.0 if i == on else 7.0))
	if on >= 0 and on != _was and a.step == PilsalTrapAnswer.Step.AIM:
		_traps[on].shed()
		if Feedback.instance:
			Feedback.instance.play(&"mat_blade", 0.0, 1.5)
	_was = on
	_look(delta)
	if _held >= 0.0:
		_held += delta
		var e := _boss.get_ref() as Enemy
		if e == null or _held > HELD_MAX or (_held > 0.3 and not BossBreak.broken(e) and not e.has_meta(BossFrame.GROGGY)):
			_held = -1.0
			_end = 0.5
			if e:
				_traps[_bit].snap_burst(Vector2.DOWN, false)  # 덫을 떨치고 일어난다
				_chains[_bit].begin_left()
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0:
			queue_free()
			return
	_pose(delta)
	_guides.queue_redraw()


## 사슬을 박은 쇠말뚝 (맨 아래 층, 한 번만 그린다).
func _draw() -> void:
	for s in _stakes:
		_brush_blot(s + Vector2(3, 5), Vector2(17, 8), Color(0, 0, 0.02, 0.45))
		draw_colored_polygon(PackedVector2Array([s + Vector2(-9, 5), s + Vector2(-9, -25), s + Vector2(9, -25), s + Vector2(9, 5)]), SteelTrapMesh.INK)
		draw_colored_polygon(PackedVector2Array([s + Vector2(-6, 3), s + Vector2(-6, -22), s + Vector2(0, -22), s + Vector2(0, 4)]), SteelTrapMesh.ramp(0.62))
		draw_colored_polygon(PackedVector2Array([s + Vector2(0, 4), s + Vector2(0, -22), s + Vector2(6, -22), s + Vector2(6, 3)]), SteelTrapMesh.ramp(0.3))
		_brush_blot(s + Vector2(0, -24), Vector2(12, 6), SteelTrapMesh.INK)
		_brush_blot(s + Vector2(0, -25), Vector2(9, 4), SteelTrapMesh.ramp(0.85))


func _brush_blot(at: Vector2, r: Vector2, c: Color) -> void:
	var p := PackedVector2Array()
	for i in 12:
		p.append(at + Vector2.from_angle(TAU * i / 12.0) * r)
	draw_colored_polygon(p, c)


## 덫 셋을 놓고 벌린다. 물린 덫은 버둥대는 다리를 따라가고 사슬이 당긴다.
func _pose(delta: float) -> void:
	modulate.a = _fade()
	var on := a.lit() if _bit < 0 and _end < 0.0 else -1
	for i in _traps.size():
		var t := _traps[i]
		t.pose(_open(i))
		if i == _bit:
			continue
		t.heat(maxf(_lit[i], 0.45 * a.charge() if i == a.near and _bit < 0 else 0.0), _t)
		t.modulate.a = move_toward(t.modulate.a, 0.35 if _bit >= 0 else 1.0, delta * 3.0)
		_chains[i].modulate.a = t.modulate.a
	if _bit < 0:
		return
	var e := _boss.get_ref() as Enemy
	if e and _end < 0.0:
		_jerk -= delta
		if _jerk <= 0.0:
			_struggle(e)
	var t := _traps[_bit]
	t.position = _leg_at()
	var c := _chains[_bit]
	var way := (_stakes[_bit] - t.position).normalized()
	c.tick(delta, _stakes[_bit], t.position + way * d.jaw_px * 0.9, 1.0)


## 다리를 빼려 버둥댄다: 사슬이 당기는 쪽으로 몸이 휘청, 사슬이 떨고 쇳소리.
func _struggle(e: Enemy) -> void:
	_jerk = JERK
	var b := PilsalLassoBody.of(e)
	if b == null:
		return
	b.side = -b.side
	b.tug_at = EnemyAttack.now_sec()
	_chains[_bit].begin_bite(_traps[_bit].position)
	if Feedback.instance:
		Feedback.instance.play(&"mat_blunt", -8.0, 1.5)


## 물린 다리의 발바닥: 화면 앞쪽 발목 (진짜 뼈), 무릎을 꿇어도 덫은 땅에 붙어 있다. 일어선 뒤에는 놓은 자리.
func _leg_at() -> Vector2:
	if _legs and MetaRef.valid(_legs.boss) and _end < 0.0:
		_legs.refresh()
		var s := _legs.shins()
		var to := (s[0] if s[0].y >= s[2].y else s[2]) + Vector2(0, SOLE)
		to.y = maxf(to.y, _legs.boss.global_position.y - SOLE)
		_foot = _foot.lerp(to, 0.35) if _t - _snap[_bit] > 0.0 else to
	return _foot


func _look(delta: float) -> void:
	var fb := Feedback.instance
	if fb == null:
		return
	var want := Vector2.ZERO
	var e := _boss.get_ref() as Enemy
	if _end < 0.0 and e and fb.player:
		want = ((e.global_position - fb.player.global_position) * LOOK).clamp(-LOOK_MAX, LOOK_MAX)
	fb.look = fb.look.lerp(want, 1.0 - exp(-(14.0 if _bit >= 0 else 7.0) * delta))


func _exit_tree() -> void:
	if Feedback.instance:
		Feedback.instance.look = Vector2.ZERO
	var e := _boss.get_ref() as Enemy if _boss else null
	if e and _bit >= 0:
		e.remove_meta(PilsalLassoBody.META)


func _open(i: int) -> float:
	if a.traps[i]["fake"]:
		return 0.0
	if _snap[i] < INF:
		return SteelTrap.snap(_t - _snap[i])
	var up := clampf((_t - 0.06 * i) / 0.28, 0.0, 1.0)  # 처음엔 다물린 채 땅에 박혔다가 철컥 벌어진다
	return up * (1.0 + 0.25 * sin(up * PI))


func _fade() -> float:
	return 1.0 if _end < 0.0 else clampf((_end - 0.2) / 0.3, 0.0, 1.0)


func _draw_guides() -> void:
	if _end >= 0.0 or _held >= 0.0 or not is_instance_valid(a.boss):
		return
	_brush.clear()
	_guide()
	_aim_line()
	_brush.flush(_guides)
	if a.leaping():
		TelegraphPaint.circle(_guides, a.aim_to, d.leap_r, a.share(), a.share() > 0.8, true, true, 0.4)


## 덫에서 멀면: 영웅 → 가장 가까운 덫으로 옅은 붓 길.
func _guide() -> void:
	var p := MetaRef.valid(a.boss.target) as Node2D
	if p == null or a.near >= 0 or a.leaping() or a.step == PilsalTrapAnswer.Step.CAUGHT:
		return
	var to := a.lure_spot(p.global_position)
	var way := to - p.global_position
	if way.length() < 60.0:
		return
	var u := way.normalized()
	var n := int((way.length() - 90.0) / 34.0)
	for i in n:  # 끊긴 붓 자국이 덫 쪽으로 흐른다
		var at := p.global_position + u * (45.0 + 34.0 * (i + fposmod(_t * 1.6, 1.0)))
		var k := sin(PI * clampf((i + fposmod(_t * 1.6, 1.0)) / n, 0.0, 1.0))
		_brush.ribbon(PackedVector2Array([at, at + u * 11.0, at + u * 22.0]), PackedFloat32Array([4.0, 10.0, 0.0]), _same(3, Color(d.frost, 0.75 * k)))


## 노리는 획: 노림이 차는 만큼 영웅 쪽으로 자란다. 뛰는 순간 한 번 번쩍.
func _aim_line() -> void:
	var p := MetaRef.valid(a.boss.target) as Node2D
	var aiming := a.step == PilsalTrapAnswer.Step.AIM
	if p == null or (not aiming and _flash <= 0.0):
		return
	var to := p.global_position if aiming else a.aim_to
	var k := a.share() if aiming else 1.0
	var from := a.home + (to - a.home).normalized() * 40.0
	var side := (to - from).orthogonal().normalized()
	var grow := 0.25 + 0.65 * k
	for lay: Array in [[1.0 + 0.8 * _flash, d.path, 0.5 if aiming else 0.8 * _flash], [0.34 + 0.5 * _flash, d.frost, 0.4 if aiming else _flash]]:
		var pts := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in 15:
			var u := i / 14.0
			pts.append(from.lerp(to, u * grow) + side * 16.0 * sin(u * grow * PI))
			wide.append((14.0 + 20.0 * u) * float(lay[0]) * (1.0 if u < 0.85 else (1.0 - u) / 0.15))
			col.append(Color(lay[1], float(lay[2]) * clampf(u * 5.0, 0.0, 1.0)))
		_brush.ribbon(pts, wide, col)


static func _same(n: int, c: Color) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(n)
	out.fill(c)
	return out
