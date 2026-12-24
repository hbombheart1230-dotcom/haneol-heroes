class_name BossGrabView
extends Node2D
## 붙잡아 던짐 그림 (갈다합 29, BossGrab): 던지는 순간 영웅 뒤로 눈바람 붓 획이 따라가고, 떨어진 자리에 눈먼지. 새 그림 없음. 그리기 둘.

const SNOW := Color(0.90, 0.95, 0.98, 0.85)
const SHADE := Color(0.20, 0.28, 0.33, 0.35)
const DUST := Color(0.93, 0.96, 0.99, 0.8)
const KEEP := 9
const FADE := 0.4

var hero: WeakRef
var _trail := PackedVector2Array()
var _strand := RopeStrand.new()
var _dust: Node2D
var _t := 0.0
var _flying := false
var _landed := -1.0
var _at := Vector2.ZERO
var _serial := 0
var _boss: WeakRef


static func make(e: Enemy) -> BossGrabView:
	if e.get_parent() == null:
		return null
	var v := BossGrabView.new()
	v._boss = weakref(e)
	v._serial = e.attack.windup_serial
	v.z_index = 6
	v._dust = Node2D.new()
	v._dust.material = RopeStrand.material()
	v._dust.draw.connect(v._draw_dust)
	v.add_child(v._dust)
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	return v


func miss(_at_pos: Vector2) -> void:
	queue_free()


func grab(p: Player) -> void:
	hero = weakref(p)
	if Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.0, 0.8)
		Feedback.instance.add_trauma(0.25, Vector2.UP)


func throw(way: Vector2) -> void:
	_flying = true
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 1.0)
		Feedback.instance.add_trauma(0.4, way)


func land(broken: bool) -> void:
	_flying = false
	_landed = _t
	var p := hero.get_ref() as Player if hero else null
	if p:  # 던져지기 전에 빠져나와도 먼지는 영웅 발밑에
		_at = p.global_position
	if not broken and Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.0, 0.9)


func _process(delta: float) -> void:
	_t += delta
	var p := hero.get_ref() as Player if hero else null
	var e := _boss.get_ref() as Enemy
	if p == null:
		if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial:
			queue_free()
		return
	if e == null and _landed < 0.0:
		land(false)
	if _flying:
		_trail.append(p.global_position + Vector2(0, -58.0 - p.hinder.lift()))
		if _trail.size() > KEEP:
			_trail.remove_at(0)
		_at = p.global_position
	elif _landed >= 0.0:
		if _trail.size() > 0:
			_trail.remove_at(0)
		if _t - _landed > FADE:
			queue_free()
			return
	queue_redraw()
	_dust.queue_redraw()


func _draw() -> void:
	if _trail.size() < 2:
		return
	var a := _trail[0]
	var b := _trail[_trail.size() - 1]
	InkPaint.along(self, InkPaint.STROKE, a, b, 62.0, SHADE)
	InkPaint.along(self, InkPaint.STROKE, a, b, 46.0, SNOW)


func _draw_dust() -> void:
	if _landed < 0.0:
		return
	var k := clampf((_t - _landed) / FADE, 0.0, 1.0)
	_strand.clear()
	for i in 7:
		var side := (i - 3) / 3.0
		_strand.puff(_at + Vector2(side * lerpf(18.0, 74.0, ease(k, 0.4)), -10.0 * k + 5.0 * sin(i * 2.1)), 44.0 + 26.0 * ease(k, 0.5), Color(DUST, DUST.a * (1.0 - k)))
	_strand.flush(_dust)
