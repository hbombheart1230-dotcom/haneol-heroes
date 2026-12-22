class_name BossSwallowView
extends Node2D
## 디버프 SWALLOW 그림의 바탕 (BossSwallow): 혀 획이 영웅을 감아 입으로 → 뱃속에 영웅의 검은 그림자가 비쳐
## 버둥대고, 두드릴 때마다 배가 불쑥 밀리며 먹 획이 튐 → 뱉는 획. 몸이 부풀고 들썩이는 것은 BossSwallow.body.

const INK := Color(0.07, 0.05, 0.05)
const TONGUE := Color(0.6, 0.3, 0.3)
const SPIT := Color(0.36, 0.44, 0.24)
const WET := Color(0.92, 0.66, 0.62)
const SHADE := Color(0.03, 0.07, 0.04, 0.72)  ## 배에 비치는 영웅 그림자
const BELLY := 0.42  ## 배 자리 = 입 높이의 이 몫
const BELLY_SCALE := 0.62
const FADE := 0.35

enum Phase { WAIT, GULP, IN, OUT }

var boss: WeakRef
var hero: WeakRef
var phase := Phase.WAIT
var _t := 0.0
var _gulp := 0.16
var _kick := 1.0
var _dir := Vector2.DOWN
var _far := Vector2.ZERO
var _serial := 0
var _mouth := Vector2.ZERO
var _brush := BrushRibbons.new()
var _pose := []  # 영웅 그림의 원래 [자리, 크기, 색, 층, 기울기]


static func make(e: Enemy) -> BossSwallowView:
	if e.get_parent() == null:
		return null
	var v := BossSwallowView.new()
	v.boss = weakref(e)
	v._serial = e.attack.windup_serial
	v._mouth = e.attack.data.debuff.mouth
	v.z_index = 7
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	return v


func gulp(p: Player, secs: float) -> void:
	hero = weakref(p)
	_gulp = maxf(secs, 0.02)
	_go(Phase.GULP)


func miss(at: Vector2) -> void:
	_far = at
	_go(Phase.OUT)
	_dir = Vector2.ZERO


## 두드렸다.
func kick() -> void:
	_kick = 0.0


func spit(to: Vector2) -> void:
	_dir = to
	_restore()
	_go(Phase.OUT)
	if Feedback.instance:
		Feedback.instance.play(&"mat_water", 0.0, 0.8)
		Feedback.instance.add_trauma(0.3, to)


func _go(p: Phase) -> void:
	phase = p
	_t = 0.0


func _exit_tree() -> void:
	_restore()  # 판이 바뀌어도 영웅이 그림자로 남지 않게


func _hero_view() -> Node2D:
	var p := hero.get_ref() as Player if hero else null
	return p.get_node_or_null("PlayerView") as Node2D if p else null


func _keep_pose(v: Node2D) -> void:
	if _pose.is_empty():
		_pose = [v.position, v.scale, v.modulate, v.z_index, v.rotation]


func _restore() -> void:
	var v := _hero_view()
	if v and not _pose.is_empty():
		v.position = _pose[0]
		v.scale = _pose[1]
		v.modulate = _pose[2]
		v.z_index = _pose[3]
		v.rotation = _pose[4]
	_pose.clear()


func _process(delta: float) -> void:
	_t += delta
	_kick += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or (phase == Phase.OUT and _t > FADE) \
			or (phase == Phase.WAIT and (e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial) and _t > 0.05):
		queue_free()
		return
	if phase == Phase.GULP:
		_carry(clampf(_t / _gulp, 0.0, 1.0))
	if phase == Phase.GULP and _t >= _gulp:
		_go(Phase.IN)
	if phase == Phase.IN:
		_tumble()
	queue_redraw()


## 혀끝에 말려 입까지: 판정 자리는 대장 발밑으로 미끄러지고, 그림만 입 높이로 떠오르며 작아진다.
func _carry(k: float) -> void:
	var v := _hero_view()
	if v == null:
		return
	_keep_pose(v)
	v.z_index = z_index + 1
	v.position = (_pose[0] as Vector2) + _mouth * k * k
	v.scale = (_pose[1] as Vector2) * lerpf(1.0, 0.4, k * k)


## 뱃속: 검은 그림자로 비쳐 버둥댄다. 두드리면 그 순간 크게 밀친다.
func _tumble() -> void:
	var v := _hero_view()
	if v == null:
		return
	_keep_pose(v)
	var down := smoothstep(0.0, 0.16, _t)
	var push := exp(-_kick * 10.0)
	v.z_index = z_index + 1
	v.modulate = (_pose[2] as Color).lerp(SHADE, down)
	v.position = (_pose[0] as Vector2) + _mouth * lerpf(1.0, BELLY, down) + Vector2(9.0 * sin(_t * 11.0) + 16.0 * push * sin(_kick * 40.0), 5.0 * cos(_t * 13.0))
	v.scale = (_pose[1] as Vector2) * (lerpf(0.4, BELLY_SCALE, down) + 0.14 * push)
	v.rotation = (_pose[4] as float) + 0.28 * sin(_t * 8.0) + 0.3 * push


func _draw() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or phase == Phase.WAIT:
		return
	var from := e.global_position + _mouth
	_brush.clear()
	if phase == Phase.GULP or (phase == Phase.OUT and _dir == Vector2.ZERO):  # 혀
		var p := hero.get_ref() as Player if hero else null
		var tip := p.global_position + Vector2(0, -30) + _mouth * pow(clampf(_t / _gulp, 0.0, 1.0), 2.0) if phase == Phase.GULP and p else from.lerp(_far, 1.0 - clampf(_t / 0.2, 0.0, 1.0))
		_tongue(from, tip)
	elif phase == Phase.OUT:  # 뱉는 침 획
		var k := clampf(_t / FADE, 0.0, 1.0)
		for i in 5:
			var d := _dir.rotated((i - 2) * 0.16)
			_streak(from + d * 220.0 * k * (1.0 - 0.12 * absf(i - 2)), d, 120.0 * (1.0 - k * 0.6), 26.0 * (1.0 - k), Color(SPIT, 1.0 - k))
	elif _kick < 0.24:  # 두드림: 배가 밀리며 사방으로 먹 획
		var k := _kick / 0.24
		for i in 9:
			var d := Vector2.from_angle(TAU * i / 9.0 + 0.2)
			_streak(e.global_position + _mouth * BELLY + d * lerpf(60.0, 150.0, sqrt(k)), d, 70.0 * (1.0 - k * 0.5), 20.0 * (1.0 - k), Color(INK, 0.9 * (1.0 - k * k)))
	_brush.flush(self)


func _tongue(from: Vector2, tip: Vector2) -> void:
	var pts := PackedVector2Array()
	var side := (tip - from).orthogonal().normalized()
	for i in 13:
		var u := i / 12.0
		pts.append(from.lerp(tip, u) + side * 10.0 * sin(u * PI * 2.0 + _t * 40.0) * (1.0 - u))
	for lay: Array in [[38.0, INK], [28.0, TONGUE], [6.0, WET]]:
		var wide := PackedFloat32Array()
		var cols := PackedColorArray()
		for i in 13:
			wide.append(float(lay[0]) * (0.75 + 0.65 * smoothstep(0.75, 1.0, i / 12.0)))
			cols.append(lay[1])
		_brush.ribbon(pts, wide, cols)


func _streak(at: Vector2, d: Vector2, long: float, w: float, color: Color) -> void:
	_brush.ribbon(PackedVector2Array([at - d * long * 0.5, at, at + d * long * 0.5]), PackedFloat32Array([w * 0.3, w, 0.0]), PackedColorArray([color, color, color]))
