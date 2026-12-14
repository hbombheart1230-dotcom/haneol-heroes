class_name PilsalCam
extends RefCounted
## 필살 카메라 (PilsalCamData): 대장 필살 마지막 칼이 치는 순간·영웅 4번 다 모아 놓기에 짧게 당겼다 돌아온다.
## 마무리 확대(ImpactFx)·광폭 멈춤(FrenzyFreeze)과 같은 카메라 표시(base_zoom·zoom_tween)를 쓴다: 그쪽 당김이 돌고 있으면 건너뜀
## (이름 붙은 더 큰 순간을 자르지 않게). 겉모습만 — 판정·시간은 그대로 (멈춤은 있는 GameTime.stop).

const PATH := "res://data/feel/pilsal_cam.tres"
## 시험·도구용 횟수 (카메라에 쌓음): 당긴 수, 예고 때문에 건너뛴 수.
const PLAYED := &"pilsal_cam_played"
const SKIPPED := &"pilsal_cam_skipped"

static var _data: PilsalCamData
## 영웅 필살을 부른 수 (도구·시험용).
static var hero_calls: int = 0


static func data() -> PilsalCamData:
	if _data == null:
		_data = load(PATH) as PilsalCamData if ResourceLoader.exists(PATH) else PilsalCamData.new()
	return _data


## 예고를 가리지 않는 가장 큰 당김 (순수 계산). half = 지금 화면 반 크기(세계 px), center = 화면 가운데,
## tells = 예고 [Vector3(x, y, 반지름)], want = 바라는 배율. 지금 화면 밖에 다 나가 있는 예고는 따지지 않는다.
static func safe_zoom(half: Vector2, center: Vector2, tells: Array[Vector3], want: float, margin: float) -> float:
	var z := want
	for t in tells:
		var dx := absf(t.x - center.x)
		var dy := absf(t.y - center.y)
		if dx - t.z > half.x or dy - t.z > half.y:
			continue
		z = minf(z, half.x / maxf(dx + t.z + margin, 1.0))
		z = minf(z, half.y / maxf(dy + t.z + margin, 1.0))
	return maxf(z, 1.0)


## 지금 예고 중인 적의 위험 자리 (몸·겨눈 끝, 반지름 = 판정 반지름 또는 띠 반 폭).
static func tells(tree: SceneTree) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if tree == null:
		return out
	for n in tree.get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.attack == null or e.attack.data == null:
			continue
		if e.attack.state != EnemyAttack.State.WINDUP:
			continue
		var d := e.attack.data
		var r := maxf(d.radius, d.width * 0.5)
		out.append(Vector3(e.global_position.x, e.global_position.y, r))
		out.append(Vector3(e.attack.target_point.x, e.attack.target_point.y, r))
	return out


## 대장 필살: 큰 박자 사슬의 마지막 칼이 칠 때 (EnemyAttackFx.strike).
static func boss_strike(e: Enemy, d: EnemyAttackData) -> void:
	var b := BossBigBeat.of(e)
	if b == null or d == null or d.follow_up != null or not b.in_chain(d):
		return
	var c := data()
	if not c.enabled:
		return
	play(c.boss_zoom)  # 예고를 가리면 당김만 건너뜀 — 흔들림·멈춤은 늘 같게 (검토 12-14)
	var fb := Feedback.instance
	if fb and fb.is_inside_tree():
		fb.add_trauma(c.boss_trauma, e.attack.aim_dir)
		GameTime.stop(fb.get_tree(), c.boss_stop, c.boss_stop_scale)


## 영웅 필살: 4번 다 모아 놓는 순간 (SkillFlow.cast_def, 영웅 넷 공통).
static func hero_release() -> void:
	hero_calls += 1
	play(data().hero_zoom)


## 당긴다. 돌려주는 값 = 당긴 배율 (안 당겼으면 0).
static func play(want: float) -> float:
	var c := data()
	var fb := Feedback.instance
	if not c.enabled or want <= 1.0 or fb == null or fb.camera == null or not fb.is_inside_tree():
		return 0.0
	var cam := fb.camera
	var old: Tween = cam.get_meta(&"zoom_tween") if cam.has_meta(&"zoom_tween") else null
	if old and old.is_valid() and old.is_running():
		cam.set_meta(SKIPPED, int(cam.get_meta(SKIPPED, 0)) + 1)
		return 0.0
	var base: Vector2 = cam.get_meta(&"base_zoom", cam.zoom)
	cam.set_meta(&"base_zoom", base)
	var half := cam.get_viewport_rect().size * 0.5 / maxf(base.x, 0.01)
	var z := safe_zoom(half, cam.get_screen_center_position(), tells(fb.get_tree()), want, c.edge_margin)
	if z < c.min_zoom:
		cam.set_meta(SKIPPED, int(cam.get_meta(SKIPPED, 0)) + 1)
		return 0.0
	var tw := cam.create_tween().set_ignore_time_scale(true)
	tw.tween_property(cam, "zoom", base * z, c.zoom_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(c.hold)
	tw.tween_property(cam, "zoom", base, c.zoom_out).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam.set_meta(&"zoom_tween", tw)
	cam.set_meta(PLAYED, int(cam.get_meta(PLAYED, 0)) + 1)
	return z
