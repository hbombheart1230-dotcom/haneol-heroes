class_name BossSwallowView
extends Node2D
## 디버프 SWALLOW 그림의 바탕 (BossSwallow): 혀 획이 영웅을 감아 입으로 → 영웅 몸 그림이 사라지고 두드릴 때마다 입에서 먹 방울이 튐 → 뱉는 획.
## 대장마다 더할 것 (볼 부풀기 등)은 그 대장 일에서.

const INK := Color(0.07, 0.05, 0.05)
const TONGUE := Color(0.6, 0.3, 0.3)
const SPIT := Color(0.36, 0.44, 0.24)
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
var _pose := []  # 영웅 그림의 원래 [자리, 크기]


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
	_show(true)
	_go(Phase.OUT)
	if Feedback.instance:
		Feedback.instance.play(&"mat_water", 0.0, 0.8)
		Feedback.instance.add_trauma(0.3, to)


func _go(p: Phase) -> void:
	phase = p
	_t = 0.0


func _exit_tree() -> void:
	_show(true)  # 판이 바뀌어도 영웅이 안 보인 채 남지 않게


func _show(on: bool) -> void:
	var p := hero.get_ref() as Player if hero else null
	var v := p.get_node_or_null("PlayerView") as CanvasItem if p else null
	if v:
		v.visible = on
		if on and not _pose.is_empty():
			v.position = _pose[0]
			v.scale = _pose[1]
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
		_show(false)
	queue_redraw()


## 혀끝에 말려 입까지: 판정 자리는 대장 발밑으로 미끄러지고, 그림만 입 높이로 떠오르며 작아진다.
func _carry(k: float) -> void:
	var p := hero.get_ref() as Player if hero else null
	var v := p.get_node_or_null("PlayerView") as Node2D if p else null
	if v == null:
		return
	if _pose.is_empty():
		_pose = [v.position, v.scale]
	v.position = (_pose[0] as Vector2) + _mouth * k * k
	v.scale = (_pose[1] as Vector2) * lerpf(1.0, 0.4, k * k)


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
	elif _kick < 0.22:  # 두드림: 입가에서 튐
		var k := _kick / 0.22
		for i in 6:
			var d := Vector2.from_angle(-PI * 0.5 + (i - 2.5) * 0.5)
			_streak(from + d * lerpf(40.0, 110.0, k), d, 34.0, 13.0 * (1.0 - k), Color(SPIT, 1.0 - k * 0.6))
	_brush.flush(self)


func _tongue(from: Vector2, tip: Vector2) -> void:
	var pts := PackedVector2Array()
	var side := (tip - from).orthogonal().normalized()
	for i in 13:
		var u := i / 12.0
		pts.append(from.lerp(tip, u) + side * 10.0 * sin(u * PI * 2.0 + _t * 40.0) * (1.0 - u))
	for lay: Array in [[36.0, INK], [26.0, TONGUE]]:
		var wide := PackedFloat32Array()
		var cols := PackedColorArray()
		for i in 13:
			wide.append(float(lay[0]) * (0.75 + 0.65 * smoothstep(0.75, 1.0, i / 12.0)))
			cols.append(lay[1])
		_brush.ribbon(pts, wide, cols)


func _streak(at: Vector2, d: Vector2, long: float, w: float, color: Color) -> void:
	_brush.ribbon(PackedVector2Array([at - d * long * 0.5, at, at + d * long * 0.5]), PackedFloat32Array([w * 0.3, w, 0.0]), PackedColorArray([color, color, color]))
