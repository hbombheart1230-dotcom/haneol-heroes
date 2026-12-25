extends GdUnitTestSuite
## 영웅 동작 빠르기 (12-24 "빨리감기 느낌", 순신·세종): 원본을 통째로 빨리 돌리지 않는다. 세종은 박자표(beats)가
## 맞닿는 순간까지 2배 아래, 맞는 자세를 3칸 넘게 붙잡는다. 순신은 빼기 느리게 → 맞는 칸이 가장 빠르게. 맞닿는 시각(피해)은 시트 그대로.

const FRAME := 1.0 / 60.0
const SWINGS := {"yi_sun_sin": ["attack", "attack2", "attack3"], "sejong": ["throw", "throw2", "throw3"]}


func _live(id: String) -> Live3DHeroData:
	return load("res://data/live3d/%s.tres" % id)


## 평타 재생 배율 (시트 초 → 실제 초).
func _speed(h: HeroData) -> float:
	return h.blade_bite.swing_speed if h.blade_bite and h.blade_bite.enabled else 1.0


func test_beat_source_holds_and_interpolates() -> void:
	var b := [[0.0, 1.0], [0.1, 1.2], [0.2, 1.2], [0.3, 1.5]]
	assert_float(ClipSlicer.beat_source(-1.0, b)).is_equal_approx(1.0, 0.0001)
	assert_float(ClipSlicer.beat_source(0.05, b)).is_equal_approx(1.1, 0.0001)
	assert_float(ClipSlicer.beat_source(0.15, b)).is_equal_approx(1.2, 0.0001)
	assert_float(ClipSlicer.beat_source(0.25, b)).is_equal_approx(1.35, 0.0001)
	assert_float(ClipSlicer.beat_source(9.0, b)).is_equal_approx(1.5, 0.0001)


func test_sejong_throws_play_near_source_speed_and_hold_the_hit() -> void:
	for id: String in ["sejong"]:
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		var sheet := h.sprite_sheet
		for k: String in SWINGS[id]:
			var why := "%s %s" % [id, k]
			var beats: Array = _live(id).clip(k).get("beats", [])
			assert_int(beats.size()).override_failure_message(why).is_greater_equal(4)
			var contact := sheet.strike_frame(k) / sheet.fps[sheet.anim_names.find(k)]
			assert_float(float(beats[1][0])).override_failure_message(why + " 맞닿는 시각").is_equal_approx(contact, 0.002)
			var pre := (float(beats[1][1]) - float(beats[0][1])) / contact * _speed(h)
			assert_float(pre).override_failure_message("%s 앞 배율 %.2f" % [why, pre]).is_between(1.0, 2.0)
			var hold := (float(beats[2][0]) - contact) / _speed(h)
			assert_float(hold).override_failure_message("%s 붙잡기 %.3f" % [why, hold]).is_greater_equal(3.0 * FRAME - 0.002)
			assert_float(float(beats[2][1]) - float(beats[1][1])).override_failure_message(why).is_less(0.03)


## 순신 리듬 (12-25 "빨리감기 작업하면서 리듬이 망가졌어"): 고르게 빠르지 않고 빼기는 느리게, 맞는 칸이 가장 빠르게, 닿은 뒤에도 흐른다.
## 칼끝이 한 칸(시트 0.025초 = 실제 1/60초)에 간 거리로 잰다. 맞닿는 시각은 시트 그대로.
func test_yi_swings_are_fastest_at_the_hit() -> void:
	var h: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var d := _live("yi_sun_sin")
	var rig: Node = auto_free((load("res://scripts/art/live3d/live3d_rig.gd") as GDScript).new())
	add_child(rig)
	rig.setup(d, (load("res://scripts/player/player_view_3d.gd") as GDScript).call("durations", h.sprite_sheet))
	rig.tree.active = false
	var sk := rig.pivot.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var tip: Vector3 = BladeTrailFx.load_data().heroes["yi_sun_sin"]["tip"]
	for k: String in SWINGS["yi_sun_sin"]:
		var contact := h.sprite_sheet.strike_frame(k) / h.sprite_sheet.fps[h.sprite_sheet.anim_names.find(k)]
		assert_bool((d.clip(k)["beats"] as Array).any(func(b: Array) -> bool: return is_equal_approx(b[0], contact))).override_failure_message(k + " 맞닿는 시각").is_true()
		var an: Animation = rig.tree.get_animation_library(&"live").get_animation(k)
		var step := PackedFloat32Array()
		var was := Vector3.INF
		for i in 16:
			var at := _tip_at(sk, an, i * _speed(h) * FRAME, tip)
			if was != Vector3.INF:
				step.append(at.distance_to(was))
			was = at
		var hit := maxf(step[5], step[6])  # 닿는 자세(0.175초)로 들어가는 두 칸: 화면에서 맞는 순간(실제 0.125초 = 7.5칸)에 보이는 칸
		assert_float(maxf(step[4], step[7])).override_failure_message(k + " 맞는 칸이 가장 빠르게").is_less(hit)
		for i in 4:
			assert_float(step[i]).override_failure_message("%s 빼기 %d칸 %.0f, 맞는 칸 %.0f" % [k, i, step[i], hit]).is_less(hit * 0.6)
		for i in range(8, 14):
			assert_float(step[i]).override_failure_message("%s 거두기 %d칸 %.0f" % [k, i, step[i]]).is_between(1.0, hit)


func _tip_at(sk: Skeleton3D, an: Animation, t: float, tip: Vector3) -> Vector3:
	for i in an.get_track_count():
		var b := sk.find_bone(an.track_get_path(i).get_concatenated_subnames())
		if b >= 0 and an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(b, an.rotation_track_interpolate(i, t))
	return sk.get_bone_global_pose(sk.find_bone("RightHand")) * tip


func test_every_beat_table_moves_forward() -> void:
	for id: String in SWINGS:
		for c in _live(id).clips:
			var beats: Array = c.get("beats", [])
			for i in range(1, beats.size()):
				assert_float(float(beats[i][0])).override_failure_message(String(c["key"])).is_greater(float(beats[i - 1][0]))
				assert_float(float(beats[i][1])).override_failure_message(String(c["key"])).is_greater_equal(float(beats[i - 1][1]))


func test_run_steps_match_the_ground_sideways() -> void:
	var view: GDScript = load("res://scripts/player/player_view_3d.gd")
	assert_float(view.call("stride_fit", Vector2(300, 0), 0.8)).is_equal_approx(0.8, 0.0001)
	assert_float(view.call("stride_fit", Vector2(0, 300), 0.8)).is_equal_approx(1.0, 0.0001)  # 위아래는 더 빨라지지 않는다
	assert_float(view.call("stride_fit", Vector2.ZERO, 0.8)).is_equal_approx(1.0, 0.0001)
	for id: String in SWINGS:
		assert_float(_live(id).run_side_mult).override_failure_message(id).is_between(0.6, 0.95)


## 순신 3타: 짧게 솟았다가 맞는 순간엔 땅에 (그림만).
func test_yi_third_hop_lands_on_the_hit() -> void:
	var c := _live("yi_sun_sin").clip("attack3")
	var hop: Array = c["hop"]
	var sheet: SpriteSheetSet = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).sprite_sheet
	var contact := sheet.strike_frame("attack3") / sheet.fps[sheet.anim_names.find("attack3")]
	assert_float(ClipSlicer.beat_source(0.0, hop)).is_equal(0.0)
	assert_float(ClipSlicer.beat_source(contact, hop)).is_equal(0.0)
	assert_float(ClipSlicer.beat_source(0.08, hop)).is_between(15.0, 45.0)


func test_only_sejong_walks_through_casts() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]:
		assert_bool(_live(id).walk_casts).override_failure_message(id).is_equal(id == "sejong")


## 순신 3D 칸은 넓어도 몸 크기(1m당 px)는 다른 때와 같다.
func test_yi_wide_view_keeps_body_size() -> void:
	var d := _live("yi_sun_sin")
	assert_float(d.frame / d.ortho_size).is_equal_approx(256.0 / 2.0, 0.001)


## 쉬는 동작은 원본보다 빠르지 않게 (12-25 "머리 건들거림": 1.4배라 머리가 좌우로 홱홱 돌았다).
func test_idle_is_calm() -> void:
	var play := Feedback.feel_data().idle_anim_speed
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]:
		var c := _live(id).clip("idle")
		var src := load(c["file"]) as Animation
		var beats: Array = c.get("beats", [])
		assert_int(beats.size()).override_failure_message(id).is_equal(2)
		assert_float(src.length / float(beats[1][0]) * play).override_failure_message(id).is_between(0.5, 1.0)
		assert_float(float(beats[1][1])).override_failure_message(id).is_equal_approx(src.length, 0.02)


const HeadSteady := preload("res://scripts/art/live3d/live3d_head_steady.gd")


## 머리 잡기: 돌아감을 줄이고, 한 틀에 튀지 않고, 몸이 크게 도는 동작에서는 끈다.
func test_head_steady_reduces_and_smooths() -> void:
	var now := Quaternion(Vector3.UP, deg_to_rad(80.0))
	var q := HeadSteady.steady(Quaternion.IDENTITY, now, 0.4, 0.08, FRAME)
	assert_float(rad_to_deg(q.get_angle())).is_between(1.0, 10.0)
	for i in 120:
		q = HeadSteady.steady(q, now, 0.4, 0.08, FRAME)
	assert_float(rad_to_deg(q.get_angle())).is_equal_approx(32.0, 0.5)
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]:
		var d := _live(id)
		assert_float(d.head_keep).override_failure_message(id).is_between(0.2, 0.6)
		for k in ["idle", "run"]:
			assert_bool(HeadSteady.holds(k, d.head_on)).override_failure_message(id).is_true()
		for k in ["dash", "hit", "death", "knock_fly", "victory"]:
			assert_bool(HeadSteady.holds(k, d.head_on)).override_failure_message(id + k).is_false()
		assert_bool(HeadSteady.holds("throw", d.head_on)).override_failure_message(id).is_equal(id == "sejong")


## 뼈대에서 실제로 머리만 앞쪽으로 돌고 목·머리 말고는 그대로, 같은 던지기가 이어지면 쌍둥이 입력으로 번갈아 섞는다.
func test_sejong_rig_steadies_head_and_alternates_repeated_throw() -> void:
	var d := _live("sejong")
	var rig: Node = auto_free((load("res://scripts/art/live3d/live3d_rig.gd") as GDScript).new())
	add_child(rig)
	rig.setup(d, _sejong_seconds())
	var sk := rig.pivot.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	assert_object(sk.get_node_or_null("HeadSteady")).is_not_null()
	rig.play_body("throw", true, 0.0, 1.0)
	assert_str(String(rig.tree.get("parameters/body/transition_request"))).is_equal("throw")
	rig.play_body("throw", true, 0.0, 1.0)
	assert_str(rig.get("_body_in")).is_equal("throw_again")
	assert_str(rig.body_anim()).is_equal("throw")
	rig.play_body("throw", true, 0.0, 1.0)
	assert_str(rig.get("_body_in")).is_equal("throw")
	rig.play_body("throw2", true, 0.0, 1.0)
	rig.play_body("throw2", true, 0.0, 1.0)
	assert_str(rig.get("_body_in")).is_equal("throw2")


func _sejong_seconds() -> Dictionary:
	var h: HeroData = load("res://data/heroes/sejong.tres")
	return (load("res://scripts/player/player_view_3d.gd") as GDScript).call("durations", h.sprite_sheet)
