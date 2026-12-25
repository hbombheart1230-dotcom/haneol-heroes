class_name PilsalFireSweep
extends Node2D
## 칼에 불을 붙여 크게 한 번 휘두르는 필살 마지막 타 (PilsalSweepData, 12-24 소다): 굳는 순간 칼에 불이 붙고 → 치켜든 채 있다가 →
## 휘두름과 같이 불길이 한쪽 끝에서 번져 나가고, 칠 때 불 머리가 영웅 자리를 지나 → 다른 쪽 끝에서 멈춘다. 등 뒤(살 곳)에는 불이 없다.
## PilsalShapeFx가 만들고 거둔다 (굳음 creep · 침 play · 접힘 drop). 판정·때는 건드리지 않는다. 시뮬(GameTime.clock)에는 없음.

var d: PilsalSweepData
var tip := Vector2.ZERO  # 부채의 꼭짓점 (대장 등 바로 뒤)
var aim := Vector2.DOWN
var half := 1.0
var _e: WeakRef
var _t := 0.0
var _hit_at := 0.8  # 칠 때 (만든 뒤 초)
var _struck := false
var _ribbon: FlowRibbonFx
var _swept := false  # 한 번만 긋는다. 띠는 마르면 제 손으로 지워져 _ribbon이 다시 null이 된다 (12-25: 그래서 싸움 끝까지 거듭 그어졌다)
var _popped := 0
var _fire: FlowTongue
var _bones: Live3DBonePoints
var _blade := Vector3.ZERO


static func make(e: Enemy, sweep: PilsalSweepData, to_strike: float) -> PilsalFireSweep:
	if e == null or sweep == null or GameTime.clock.is_valid() or not PilsalRange.active(e) or e.get_parent() == null:
		return null
	var v := PilsalFireSweep.new()
	v.d = sweep
	v._e = weakref(e)
	v._hit_at = to_strike
	var dir: Vector2 = e.get_meta(PilsalRange.DIR)
	v.tip = (e.get_meta(PilsalRange.CENTER) as Vector2) + dir * PilsalRange.exit_of(e)
	v.aim = -dir
	v.half = PI - deg_to_rad(PilsalRange.size_of(e))
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)
	v.global_position = Vector2.ZERO
	v._light(e, to_strike + sweep.ribbon.draw)
	return v


## 불길이 지나는 각 (순수): 길 s (0~1) → 꼭짓점에서의 쪽.
static func way(aim_dir: Vector2, half_rad: float, side: float, s: float) -> Vector2:
	return aim_dir.rotated(side * lerpf(-half_rad, half_rad, s))


## 칼에 불을 붙인다 (칼끝 띠 자료에 칼끝이 있는 3D 대장만).
func _light(e: Enemy, secs: float) -> void:
	var trail := BladeTrailFx.load_data()
	var rig := EnemySprite3D.rig_of(e)
	if d.blade == null or trail == null or rig == null or not trail.enemies.has(String(e.data.id)):
		return
	var c: Dictionary = trail.enemies[String(e.data.id)]
	_blade = c.get("tip", Vector3.ZERO)
	_bones = Live3DBonePoints.new(rig, PackedStringArray([String(c.get("bone", "RightHand"))]))
	_fire = FlowTongue.make(e, d.blade, secs)
	_fire.z_index = 1
	_hold_blade(e)
	if Feedback.instance:
		Feedback.instance.play(d.light_sfx, 0.0, 0.8)


func _hold_blade(e: Enemy) -> void:
	if not is_instance_valid(_fire) or not _bones.ready() or _bones.ids[0] < 0:
		return
	var hand: Transform3D = _bones._skel.global_transform * _bones._skel.get_bone_global_pose(_bones.ids[0])
	var a := _bones.to_node(e, e, _bones.rig.call("screen_px", hand * (_blade * 0.2)))
	var b := _bones.to_node(e, e, _bones.rig.call("screen_px", hand * _blade))
	_fire.lay(a, b, maxf(a.distance_to(b), 40.0) * d.blade_h)


## 친다: 불 머리를 영웅 자리에 맞춘다 (멈칫 동안 그 자리에 선다).
func strike() -> void:
	_struck = true
	if not _swept:
		_sweep()
	if is_instance_valid(_ribbon):
		_ribbon._t = d.ribbon.draw * 0.5
	_t = _hit_at


func _sweep() -> void:
	_swept = true
	_ribbon = FlowRibbonFx.cone(self, d.ribbon, tip, aim, d.radius, rad_to_deg(half * 2.0), d.side)
	if Feedback.instance:
		Feedback.instance.play(d.swing_sfx, 0.0, 0.75)


func _process(delta: float) -> void:
	_t += delta
	var e := _e.get_ref() as Enemy
	if not _struck and (e == null or not PilsalRange.active(e)):  # 치기 전에 접혔다
		if is_instance_valid(_fire):
			_fire.queue_free()
		queue_free()
		return
	if e:
		_hold_blade(e)
		if not _struck and e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.has_meta(BossPilsalAnswer.ATTACK_MUST):
			_hit_at = _t + e.attack.windup_left()  # 늦춰 치면 (지옥 반 박자) 불길도 그만큼 늦게
	var from := _hit_at - d.ribbon.draw * 0.5
	if not _swept and _t >= from:
		_sweep()
	while d.pop and _popped < d.pops and _t >= from + d.ribbon.draw * (_popped + 0.5) / d.pops:
		var out := way(aim, half, d.side, (_popped + 0.5) / d.pops)
		FlowBurstFx.play(self, d.pop, tip + out * d.pop_at, out, d.pop_px)
		_popped += 1
	if _struck and _popped >= d.pops and get_child_count() == 0:
		queue_free()
