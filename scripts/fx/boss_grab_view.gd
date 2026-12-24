class_name BossGrabView
extends Node2D
## 붙잡아 던짐 그림 (갈다합 29, BossGrab): 대장이 곧게 서서 팔을 옆으로 치켜들고(drive) 영웅은 그 손에 매달린다 — 두 몸이 안 겹쳐 '들렸다'가 보이게
## (겹쳐 있을 땐 처음 보는 눈이 서로 때리는 줄 알았다, 12-24). 발밑 땅에는 떨어진 그림자. 던지면 팔을 휘두르고 영웅 뒤로 바람 획, 떨어진 자리에 흙먼지.
## 새 그림 없음. 그리기 셋 (땅 그림자 · 획 · 먼지).

const SNOW := Color(0.90, 0.95, 0.98, 0.85)
const SHADE := Color(0.20, 0.28, 0.33, 0.35)
const DUST := Color(0.90, 0.83, 0.72, 0.85)
const KEEP := 15
const FADE := 0.55
const POSE := "l1_attack2"  ## 치켜든 팔이 화면 왼쪽으로 나오는 동작
const RAISED := 0.55  ## 그 시각 (동작 처음부터 초) · 휘두르고 난 시각
const SWUNG := 1.15
const FACE := Vector2(1.0, 0.4)
const SWING := 0.26

var hero: WeakRef
var _trail := PackedVector2Array()
var _strand := RopeStrand.new()
var _dust: Node2D
var _ground: Node2D
var _legs: LassoLegs
var _held := false
var _thrown_at := -1.0
var _way := Vector2.LEFT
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
	v._legs = LassoLegs.new(e)
	v._ground = Node2D.new()
	v._ground.z_as_relative = false
	v._ground.draw.connect(v._draw_ground)
	v.add_child(v._ground)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 땅 그림자는 몸 뒤
	v.global_position = Vector2.ZERO
	return v


## 대장 몸 (EnemySprite3D.sync): 들고 있는 동안 팔을 치켜든 채, 던진 뒤 SWING초 동안 휘두른다. 맡았으면 true.
static func drive(e: Enemy, rig: Node) -> bool:
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v == null or not v._held or e.is_stunned():
		return false
	var since := v._t - v._thrown_at if v._thrown_at >= 0.0 else -1.0
	if since > SWING + 0.18:
		return false
	rig.set_facing(FACE if since < 0.0 else v._way + Vector2(0, 0.3), e.get_physics_process_delta_time())
	rig.play_body(POSE, false, RAISED if since < 0.0 else lerpf(RAISED, SWUNG, smoothstep(0.0, 1.0, minf(since / SWING, 1.0))), 0.0)
	return true


func miss(_at_pos: Vector2) -> void:
	queue_free()


func grab(p: Player) -> void:
	hero = weakref(p)
	_held = true
	if Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.0, 0.8)
		Feedback.instance.add_trauma(0.25, Vector2.UP)


func throw(way: Vector2) -> void:
	_flying = true
	_thrown_at = _t
	_way = way
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 1.0)
		Feedback.instance.add_trauma(0.4, way)


func land(broken: bool) -> void:
	_flying = false
	if _thrown_at < 0.0:  # 던지기 전에 빠져나감: 팔을 곧 내린다
		_held = false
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
		_trail.append(_legs.waist(p))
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
	_ground.queue_redraw()


## 던져진 길: 영웅 쪽이 굵고 뒤로 가늘어지는 바람 획.
func _draw() -> void:
	if _trail.size() < 3:
		return
	var a := _trail[_trail.size() - 1]
	var b := _trail[0]
	if a.distance_to(b) < 30.0:
		return
	InkPaint.along(self, InkPaint.STROKE, a, b, 74.0, SHADE)
	InkPaint.along(self, InkPaint.STROKE, a, b, 54.0, SNOW)


## 들린·날아가는 몸의 땅 그림자: 발과 떨어져 있어야 떠 있는 것이 보인다.
func _draw_ground() -> void:
	var p := hero.get_ref() as Player if hero else null
	if p == null or not _held or _landed >= 0.0:
		return
	InkPaint.stain(_ground, p.global_position + Vector2(0, 2), 30.0, Color(0.03, 0.02, 0.02, 0.5), 0.42)


func _draw_dust() -> void:
	if _landed < 0.0:
		return
	var k := clampf((_t - _landed) / FADE, 0.0, 1.0)
	_strand.clear()
	for i in 11:
		var side := (i - 5) / 5.0
		_strand.puff(_at + Vector2(side * lerpf(16.0, 104.0, ease(k, 0.35)), -16.0 * k * (1.0 - absf(side) * 0.6) + 6.0 * sin(i * 2.1)), 58.0 + 40.0 * ease(k, 0.5), Color(DUST, DUST.a * (1.0 - k * k)))
	_strand.flush(_dust)
