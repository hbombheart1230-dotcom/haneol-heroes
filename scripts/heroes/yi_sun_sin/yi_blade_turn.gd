class_name YiBladeTurn
extends Node
## 칼바람 막타: 칼과 훑는 획(YiSweepStroke)이 한 몸으로 돈다 (사용자 12-28 "칼이랑 맞추고"). 휘두르는 동작(storm4) 위에
## 3D 몸을 더 돌려 틀마다 화면 속 손 → 칼끝 방향 = 획 방향, 획의 뿌리 = 손. 그림만 (판정은 YiFinalWave, 3D 몸이 없으면 안 붙는다).

const HOLD := 0.1  ## 다 훑은 뒤 그대로 있는 초
const BACK := 0.12  ## 다시 겨눈 쪽을 보는 초

var view: PlayerView
var rig: Node
var stroke: YiSweepStroke
var run: YiStormRun
var lead := 0.15  ## 획이 나오기까지 남은 초 (칼을 뒤로 빼는 동안)
var t := 0.0
var _from := 0.0
var _yaw := 0.0
var _skel: Skeleton3D
var _bone := -1
var _tip := Vector3.ZERO


## 막타 hit_in초 전 lead초부터 (몸의 당김과 같은 때).
static func plan(ctx: SkillContext, n: YiSweepStroke, hit_in: float, pull: float) -> void:
	if ctx == null or n == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var r := ctx.player.get_meta(YiStormRun.META) as YiStormRun if ctx.player.has_meta(YiStormRun.META) else null
	if r == null or r.ctx != ctx or r.left:  # 짝패가 따로 부른 칼바람에는 영웅 몸이 따라가지 않는다
		return
	var id := n.get_instance_id()
	TickDelay.after(ctx.player, maxf(hit_in - pull, 0.0), func() -> void:
		var m := instance_from_id(id) as YiSweepStroke if is_instance_id_valid(id) else null
		if m == null or r.finished:
			return
		if r.left:
			_to_shadow(m, r)
		else:
			_start(BodyMotion.view_of(ctx.player), m, r, pull))


static func _start(v: PlayerView, n: YiSweepStroke, r: YiStormRun, pull: float) -> void:
	var trail := BladeTrailFx.of(r.player)
	if v == null or not (&"blade_face" in v) or trail == null or not trail._boned():
		return
	var me := YiBladeTurn.new()
	me.view = v
	me.rig = v.get("rig")
	me.stroke = n
	me.run = r
	me.lead = maxf(pull - n.t_in - n.t_sweep * 0.5, 0.01)
	me._skel = trail._skel
	me._bone = trail._bone
	me._tip = trail._tip
	me._yaw = me.rig.get("_yaw")
	me._from = me._yaw
	me.process_priority = 100  # 동작과 획이 이번 틀의 자세를 정한 뒤
	v.add_child(me)


func _process(delta: float) -> void:
	t += delta
	if not is_instance_valid(rig) or run.left or run.cancelled or run.player.is_dead() or not view.rig_alias or (run.finished and (view.is_moving() or run.player.is_dashing())):
		if run.left and is_instance_valid(stroke):
			_to_shadow(stroke, run)
		queue_free()
		return
	var on := is_instance_valid(stroke)
	var at := stroke.t if on and stroke.is_inside_tree() else 0.0
	var over := at - (stroke.t_in + stroke.t_sweep if on else 0.0)
	if not on or over >= HOLD + BACK:
		queue_free()
		return
	if over >= HOLD:  # 다시 겨눈 쪽으로
		_face(lerp_angle(_yaw, atan2(stroke.dir.x, stroke.dir.y), smoothstep(0.0, 1.0, (over - HOLD) / BACK)))
		return
	var want := stroke.dir.angle() + stroke.side * float(stroke.pose(at)["ang"])
	var goal := solve(blade_local(), want, _yaw)
	if at <= 0.0:  # 칼을 뒤로 빼며 획이 나올 각까지
		_yaw = lerp_angle(_from, goal, smoothstep(0.0, 1.0, t / lead))
	else:
		_yaw = goal
	_face(_yaw)
	if at > 0.0:
		var root := hand_at()
		if root != Vector2.INF:
			stroke.center = root - Vector2.from_angle(want) * stroke.r0


## 영웅이 떠났으면 획의 뿌리는 그림자의 손으로.
static func _to_shadow(n: YiSweepStroke, r: YiStormRun) -> void:
	if is_instance_valid(r.shadow):
		n.center = r.center + Vector2(0.0, -r.shadow.data.hand_px)


func _face(yaw: float) -> void:
	var v := Vector2(sin(yaw), cos(yaw))
	view.set("blade_face", v)
	rig.call("set_facing", v, 10.0)


func _exit_tree() -> void:
	if is_instance_valid(view):
		view.set("blade_face", Vector2.ZERO)


## 손 → 칼끝 (몸이 앞을 볼 때의 3D 방향).
func blade_local() -> Vector3:
	var h := _skel.global_transform * _skel.get_bone_global_pose(_bone)
	return (rig.get("pivot") as Node3D).global_transform.basis.orthonormalized().inverse() * (h * _tip - h.origin)


## 손의 화면 속 자리 (2D 세계).
func hand_at() -> Vector2:
	var trail := BladeTrailFx.of(run.player)
	return trail.hand_at() if trail != null else Vector2.INF


## 화면 속 손 → 칼끝 각 (몸이 yaw만큼 돌았을 때).
func screen_angle(blade: Vector3, yaw: float) -> float:
	return ((rig.call("screen_px", Basis(Vector3.UP, yaw) * blade) as Vector2) - (rig.call("screen_px", Vector3.ZERO) as Vector2)).angle()


## 칼이 want 쪽을 가리키게 하는 몸의 각: 5도씩 훑고 0.5도씩 다듬는다 (비스듬한 화면이라 식 하나로 안 떨어진다). 비슷하면 near에 가까운 쪽.
func solve(blade: Vector3, want: float, near: float) -> float:
	var best := near
	var cost := INF
	for i in range(-36, 36):
		var y := near + deg_to_rad(i * 5.0)
		var c := absf(angle_difference(screen_angle(blade, y), want)) + absf(i) * 0.0005
		if c < cost:
			cost = c
			best = y
	var mid := best
	for i in range(-9, 10):
		var y := mid + deg_to_rad(i * 0.5)
		var c := absf(angle_difference(screen_angle(blade, y), want))
		if c < cost:
			cost = c
			best = y
	return best
