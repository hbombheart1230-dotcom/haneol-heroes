class_name PilsalTrapView
extends Node2D
## 이만주 필살 답 그림 (PilsalTrapAnswer, 12-23): 벌어진 쇠덫 셋 · 이만주에게서 자라 나오는 노리는 획 하나 · 덮칠 자리.
## 획이 덫을 지나면 덫 앞에서 멎고 덫이 밝아진다 ("이대로 서 있으면 된다"). 획이 다 자라는 때 = 도약. 굳으면 떨어질 자리에 붉은 원.
## 물리면 덫의 앞줄이 이만주 발 위로 다물려, 기꺾이 끝날 때까지 물고 있다. 그리기: 바닥 한 묶음 + 위 한 묶음.

const HELD_MAX := 6.0

var a: PilsalTrapAnswer
var d: HuntTrapData
var _t := 0.0
var _snap: Array[float] = []  # 다물리기 시작한 때 (INF = 열림)
var _lit := 0.0
var _end := -1.0
var _held := -1.0
var _bit := -1
var _boss: WeakRef
var _brush := BrushRibbons.new()
var _top: Node2D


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
	host.add_child(v)
	host.move_child(v, 0)
	v.global_position = Vector2.ZERO
	return v


func _ready() -> void:
	_top = Node2D.new()
	_top.z_as_relative = false
	_top.z_index = 18
	_top.draw.connect(_draw_top)
	add_child(_top)


## 덫 i가 헛다물렸다 (영웅이 밟음).
func snap(i: int) -> void:
	_snap[i] = _t
	IceSpikes.burst(get_parent(), a.traps[i]["at"], d.jaw_px * 0.7)


func bite(i: int, way: Vector2) -> void:
	_snap[i] = _t
	_bit = i
	IceSpikes.burst(get_parent(), a.traps[i]["at"], d.jaw_px * 1.5, way)


## 도약이 떨어졌다: 지나온 길 한 획과 내려찍은 자리.
func landed(from: Vector2, to: Vector2) -> void:
	LeapTrail.play(get_parent(), from, to)
	if a.caught < 0:
		IceSpikes.burst(get_parent(), to, d.leap_r * 0.95, (to - from).normalized())


func finish(won: bool) -> void:
	if won and _bit >= 0:
		_held = 0.0
	else:
		_end = 0.3


func _process(delta: float) -> void:
	_t += delta
	var want := 1.0 if _end < 0.0 and _held < 0.0 and a.hid >= 0 else 0.0
	_lit = move_toward(_lit, want, delta * 7.0)
	for i in _snap.size():
		if i != _bit and _snap[i] < INF and _end < 0.0 and _held < 0.0 and a.open(i):
			_snap[i] = INF  # 다시 벌어짐
	if _held >= 0.0:
		_held += delta
		var e := _boss.get_ref() as Enemy
		if e == null or _held > HELD_MAX or (_held > 0.3 and not BossBreak.broken(e) and not e.has_meta(BossFrame.GROGGY)):
			_held = -1.0
			_end = 0.3
			if e:
				IceSpikes.burst(get_parent(), a.traps[_bit]["at"], d.jaw_px)
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0:
			queue_free()
			return
	queue_redraw()
	_top.queue_redraw()


func _open(i: int) -> float:
	if _snap[i] < INF:
		return TrapJaws.snap(_t - _snap[i])
	var up := clampf((_t - 0.06 * i) / 0.28, 0.0, 1.0)  # 처음엔 다물린 채 땅에 박혔다가 철컥 벌어진다
	return up * (1.0 + 0.25 * sin(up * PI))


func _fade() -> float:
	return 1.0 if _end < 0.0 else clampf(_end / 0.3, 0.0, 1.0)


func _draw() -> void:
	_brush.clear()
	var f := _fade()
	for i in a.traps.size():
		var at: Vector2 = a.traps[i]["at"]
		var hot := _lit if i == a.hid or i == a.caught else 0.0
		TrapJaws.frost(_brush, at, d.jaw_px, d, clampf(_t / 0.4, 0.0, 1.0), (0.45 if a.traps[i]["fake"] else 1.0) * f)
		if a.traps[i]["fake"]:
			TrapJaws.mound(_brush, at, d.jaw_px * 0.95, d, f)
			continue
		if _held >= 0.0 and i != _bit:
			continue
		var r := d.jaw_px * (1.0 + 0.1 * hot * (0.6 + 0.4 * sin(_t * 14.0)))
		TrapJaws.row(_brush, at, r, _open(i), -1.0, d, hot, f)
		if i != _bit:
			TrapJaws.row(_brush, at, r, _open(i), 1.0, d, hot, f)
	if _end < 0.0 and _held < 0.0:
		_aim_line()
	_brush.flush(self)
	if _end < 0.0 and _held < 0.0 and a.locked:
		TelegraphPaint.circle(self, a.aim_to, d.leap_r, a.share() if a.step == PilsalTrapAnswer.Step.AIM and a.extra else 1.0, a.step == PilsalTrapAnswer.Step.LEAP, true, true, 0.4)


## 노리는 획: 노림이 차는 만큼 자란다. 덫이 막으면 덫에서 멎는다.
func _aim_line() -> void:
	if a.step != PilsalTrapAnswer.Step.AIM:
		return
	var p := MetaRef.valid(a.boss.target) as Node2D
	if p == null:
		return
	var to := a.aim_to if a.locked else p.global_position
	if a.hid >= 0:
		to = a.traps[a.hid]["at"]
	var k := clampf((EnemyAttack.now_sec() - a.t0) / maxf(a.leap_at - a.t0, 0.01), 0.0, 1.0)
	var from := a.home + (to - a.home).normalized() * 40.0
	var side := (to - from).orthogonal().normalized()
	var grow := 0.25 + 0.75 * k
	for lay: Array in [[1.0, d.path, 0.42 + 0.4 * maxf(_lit, 1.0 if a.locked else 0.0)], [0.34, d.frost, 0.35 + 0.6 * _lit]]:
		var pts := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in 15:
			var u := i / 14.0
			pts.append(from.lerp(to, u * grow) + side * 16.0 * sin(u * grow * PI))
			wide.append((14.0 + 20.0 * u) * float(lay[0]) * (1.0 if u < 0.85 else (1.0 - u) / 0.15))
			col.append(Color(lay[1], float(lay[2]) * clampf(u * 5.0, 0.0, 1.0)))
		_brush.ribbon(pts, wide, col)


## 위 층: 물린 덫의 앞줄이 발을 덮는다.
func _draw_top() -> void:
	if _bit < 0:
		return
	_brush.clear()
	TrapJaws.row(_brush, a.traps[_bit]["at"], d.jaw_px, _open(_bit), 1.0, d, 0.6 * exp(-(_t - _snap[_bit]) * 3.0), _fade())
	_brush.flush(_top)
