class_name BossGrabView
extends Node2D
## 붙잡아 던짐 그림 (갈다합 29, BossGrab): 대장이 곧게 서서 팔을 옆으로 치켜들고(drive) 영웅은 그 손에 매달린다 — 두 몸이 안 겹쳐 '들렸다'가 보이게
## (겹쳐 있을 땐 처음 보는 눈이 서로 때리는 줄 알았다, 12-24). 발밑 땅에는 떨어진 그림자. 던지면 팔을 휘두르고 영웅 뒤로 바람 획, 떨어진 자리에 흙먼지.
## 새 그림 없음. 그리기 셋 (땅 그림자 · 획 · 먼지).

const SNOW := Color(0.90, 0.95, 0.98, 0.85)
const DUST := Color(0.90, 0.83, 0.72, 0.85)
const FADE := 0.55
const GLOVE := Color(0.10, 0.07, 0.055)  ## 움켜쥔 손 (가죽 장갑·흰 털 소매: 갈다합 옷 그대로)
const KNUCKLE := Color(0.47, 0.34, 0.24)
const CUFF := Color(0.95, 0.94, 0.90)
const FINGERS := 4
const POSE := "l1_attack2"  ## 치켜든 팔이 화면 왼쪽으로 나오는 동작
const RAISED := 0.55  ## 그 시각 (동작 처음부터 초) · 휘두르고 난 시각
const SWUNG := 1.15
const FACE := Vector2(1.0, 0.4)
const SWING := 0.26

var hero: WeakRef
var _wind := FlingWind.new()
var _hush := HeroArtHush.new()
var _strand := RopeStrand.new()
var _dust: Node2D
var _ground: Node2D
var _legs: LassoLegs
var _held := false
var _held_at := 0.0
var _thrown_at := -1.0
var _way := Vector2.LEFT
var _feet: Live3DBonePoints
var _rig: WeakRef
var _sunk := 0.0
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
	if v == null:
		return false
	if not v._held or e.is_stunned():  # 빠져나갔거나 비틀거림: 내려 둔 몸을 곧바로 되돌린다
		v._rise()
		return false
	var since := v._t - v._thrown_at if v._thrown_at >= 0.0 else -1.0
	if since > SWING + 0.18:
		v._rise()
		return false
	rig.set_facing(FACE if since < 0.0 else v._way + Vector2(0, 0.3), e.get_physics_process_delta_time())
	rig.play_body(POSE, false, RAISED if since < 0.0 else lerpf(RAISED, SWUNG, smoothstep(0.0, 1.0, minf(since / SWING, 1.0))), 0.0)
	v._plant(rig)
	return true


## 이 동작은 뛰어오르며 치켜들어 몸이 땅에서 뜬다: 두 발 뼈가 선 높이에 오도록 그만큼 내린다.
func _plant(rig: Node) -> void:
	if _feet == null or _feet.rig != rig:
		_feet = Live3DBonePoints.new(rig, PackedStringArray(["LeftFoot", "RightFoot"]))
		_rig = weakref(rig)
	if not _feet.ready() or _feet.ids[0] < 0 or _feet.ids[1] < 0:
		return
	var sk := _feet._skel
	var to: Transform3D = rig.pivot.global_transform.affine_inverse() * sk.global_transform
	var up := INF
	for i in _feet.ids:
		up = minf(up, (to * sk.get_bone_global_pose(i).origin).y - (to * sk.get_bone_global_rest(i).origin).y)
	_sunk = lerpf(_sunk, maxf(up, 0.0), 0.5)
	rig.set_fall(0.0, 0.0, -_sunk)


func _rise() -> void:
	var rig: Node = _rig.get_ref() if _rig else null
	if rig and _sunk > 0.0 and rig._fall == Vector4(0.0, 0.0, -_sunk, 0.0):  # 그새 쓰러짐이 맡았으면 두고
		rig.set_fall(0.0, 0.0)
	_sunk = 0.0


func _exit_tree() -> void:
	_hush.clear()
	_rise()


func miss(_at_pos: Vector2) -> void:
	queue_free()


func grab(p: Player) -> void:
	hero = weakref(p)
	_held = true
	_held_at = _t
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
	_hush.tick(hero != null and _landed < 0.0, delta)
	var p := hero.get_ref() as Player if hero else null
	var e := _boss.get_ref() as Enemy
	if p == null:
		if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial:
			queue_free()
		return
	if e == null and _landed < 0.0:
		land(false)
	if _flying:
		_wind.follow(_legs.waist(p))
		_at = p.global_position
	elif _landed >= 0.0:
		_wind.fade(delta)
		if _t - _landed > FADE:
			queue_free()
			return
	queue_redraw()
	_dust.queue_redraw()
	_ground.queue_redraw()


func _draw() -> void:
	_wind.draw(self, SNOW)
	_draw_grip()


## 허리를 감아 쥔 손 (33: 처음 보는 눈 넷 다 "나를 붙든 손이나 줄이 안 보인다"): 대장 쪽에서 몸 앞을 가로질러 감는 손가락 넷과 털 소매. 던지는 순간 놓는다.
func _draw_grip() -> void:
	var p := hero.get_ref() as Player if hero else null
	var e := _boss.get_ref() as Enemy
	if p == null or e == null or not _held or _thrown_at >= 0.0 or _landed >= 0.0:
		return
	var k := smoothstep(0.0, 0.12, _t - _held_at)
	var at := _legs.waist(p)
	var side := 1.0 if e.global_position.x >= at.x else -1.0
	var squeeze := 1.0 + 0.05 * sin(_t * 25.0)  # 버둥거림과 함께 조인다
	for i in FINGERS:
		var y := lerpf(-25.0, 23.0, i / (FINGERS - 1.0))
		var pts := PackedVector2Array()
		for n in 5:
			var u := n / 4.0
			pts.append(at + Vector2(side * lerpf(40.0, lerpf(38.0, -27.0, k), u) * squeeze, y + 9.0 * sin(u * PI) + 5.0 * u))
		InkPaint.path(self, InkPaint.EDGE, pts, 19.0, Color(GLOVE, k))
		InkPaint.path(self, InkPaint.EDGE, pts, 10.0, Color(KNUCKLE, k))
	for i in 3:
		InkPaint.stamp(self, InkPaint.DOT, at + Vector2(side * 45.0, lerpf(-24.0, 26.0, i * 0.5)), i * 2.1, Vector2(38, 34), Color(GLOVE, k))
		InkPaint.stamp(self, InkPaint.DOT, at + Vector2(side * 46.0, lerpf(-24.0, 26.0, i * 0.5)), i * 2.1, Vector2(31, 27), Color(CUFF, k))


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
