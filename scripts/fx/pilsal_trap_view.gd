class_name PilsalTrapView
extends Node2D
## 이만주 필살 답 그림 (PilsalTrapAnswer, 12-23): 벌어진 쇠덫 셋 · 이만주에게서 영웅으로 자라는 노리는 획 · 뛰면 떨어질 자리에 붉은 원.
## 영웅이 덫 곁에 서면 이빨이 하나씩 밝아지다가 철컥 곤두서며 환해진다 (뛰는 순간 밝은 덫만 문다). 노리는 이만주와 물린 자리가
## 화면에 들어오게 화면을 그쪽으로 조금 기울인다 (Feedback.look, 판정은 그대로). 덫에서 멀면 가장 가까운 덫으로 가는 옅은 붓 길.
## 물리면 덫의 앞줄이 이만주 발 위로 다물려, 기꺾이 끝날 때까지 물고 있다. 그리기: 바닥 한 묶음 + 위 한 묶음 (+ 붉은 원).

const HELD_MAX := 6.0
const LOOK := 0.65  # 기울이는 몫 · 가장 많이(px)
const LOOK_MAX := Vector2(120, 230)

var a: PilsalTrapAnswer
var d: HuntTrapData
var _t := 0.0
var _snap: Array[float] = []  # 다물리기 시작한 때 (INF = 열림)
var _lit := PackedFloat32Array()  # 덫마다 밝기
var _flash := 0.0
var _pop := 0.0  # 막 밝아진 덫이 튀는 몫
var _was := -1
var _end := -1.0
var _held := -1.0
var _bit := -1
var _foot := Vector2.ZERO  # 물린 발 자리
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
		v._lit.append(0.0)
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


## 뛰었다: 노리던 획이 한 번 번쩍한다.
func go() -> void:
	_flash = 1.0


func bite(i: int, way: Vector2) -> void:
	_snap[i] = _t
	_bit = i
	_foot = a.traps[i]["at"]
	IceSpikes.burst(get_parent(), a.traps[i]["at"], d.jaw_px * 1.5, way)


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
	_t += delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	var on := a.lit() if _end < 0.0 and _held < 0.0 else -1
	for i in _lit.size():
		_lit[i] = move_toward(_lit[i], 1.0 if i == on else 0.0, delta * (16.0 if i == on else 7.0))
	_pop = maxf(_pop - delta * 5.0, 0.0)
	if on >= 0 and on != _was and a.step == PilsalTrapAnswer.Step.AIM:
		_pop = 1.0
		IceSpikes.burst(get_parent(), a.traps[on]["at"], d.jaw_px * 1.15)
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
				IceSpikes.burst(get_parent(), _at(_bit), d.jaw_px)
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0:
			queue_free()
			return
	queue_redraw()
	_top.queue_redraw()


## 화면을 이만주 쪽으로 (영웅은 늘 화면 가운데 가까이).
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


## 덫 자리. 물린 덫은 발에 매달려 간다 (기꺾 때 몸이 밀려나도 발을 놓지 않게).
func _at(i: int) -> Vector2:
	if i == _bit:
		var e := _boss.get_ref() as Enemy
		if e and _end < 0.0:
			_foot = e.global_position
		return _foot
	return a.traps[i]["at"]


func _open(i: int) -> float:
	if a.traps[i]["fake"]:
		return 0.04
	if _snap[i] < INF:
		return TrapJaws.snap(_t - _snap[i])
	var up := clampf((_t - 0.06 * i) / 0.28, 0.0, 1.0)  # 처음엔 다물린 채 땅에 박혔다가 철컥 벌어진다
	return up * (1.0 + 0.25 * sin(up * PI))


func _fade() -> float:
	return 1.0 if _end < 0.0 else clampf((_end - 0.2) / 0.3, 0.0, 1.0)


func _draw() -> void:
	_brush.clear()
	var f := _fade()
	var on := a.lit()
	for i in a.traps.size():
		var at := _at(i)
		var hot := _lit[i]
		TrapJaws.frost(_brush, at, d.jaw_px * (1.0 + 0.25 * hot), d, clampf(_t / 0.4, 0.0, 1.0), (0.4 if a.traps[i]["fake"] else 1.0) * f)
		if _held >= 0.0 and i != _bit:
			continue
		var r := d.jaw_px * (1.0 + 0.08 * hot + (0.3 * _pop if i == on else 0.0))
		var fill := a.charge() if i == a.near else 0.0
		TrapJaws.row(_brush, at, r, _open(i), -1.0, d, hot, f, fill)
		if i != _bit:
			TrapJaws.row(_brush, at, r, _open(i), 1.0, d, hot, f, fill)
	if _end < 0.0 and _held < 0.0:
		_guide()
		_aim_line()
	_brush.flush(self)
	if _end < 0.0 and _held < 0.0 and a.leaping():
		TelegraphPaint.circle(self, a.aim_to, d.leap_r, a.share(), a.share() > 0.8, true, true, 0.4)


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
		_brush.ribbon(PackedVector2Array([at, at + u * 11.0, at + u * 22.0]), PackedFloat32Array([4.0, 10.0, 0.0]), TrapJaws._tint(3, Color(d.steel, 0.6 * k)))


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


## 위 층: 물린 덫의 앞줄이 발을 덮는다.
func _draw_top() -> void:
	if _bit < 0:
		return
	_brush.clear()
	TrapJaws.row(_brush, _at(_bit), d.jaw_px, _open(_bit), 1.0, d, 0.6 * exp(-(_t - _snap[_bit]) * 3.0), _fade())
	_brush.flush(_top)
