extends GdUnitTestSuite
## 공격 그림이 걷기 그림과 같은 쪽을 보는지 (12-29: 방패병·신라 왜·왜구·자객·초충도 열세 시트가 등을 보이고 쳤다).
## 까닭은 굽기 일감의 공격 동작에 붙은 "yaw": 180 — 뼈 방향을 맞춰 옮긴("aim") 몸은 이미 앞을 보므로 반 바퀴 더 돌면 뒤를 본다.
## 그림에서 앞뒤를 자동으로 재기 어려워, 많이 돌린 공격 동작은 여덟 방향을 눈으로 본 목록에 있어야 한다.

const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
const JOBS := "res://tools/bake/jobs/"
const ENEMIES := "res://data/enemies/"

## 돌려야 앞을 보는 것 (옆으로 겨누는 총 쏘기). 여덟 방향을 보고 적는다.
const SEEN := ["waegun_gunner", "noryang_gunner", "my_gun_leader"]

## 늘 3D로 나와 구운 공격 칸은 화면에 안 나오는 것. 3D는 yaw를 쓰지 않는다. 구운 그림으로 나오게 되면 시험이 떨어진다.
const ONLY_3D := ["fg_rider", "gu_ink_beast", "gu_ink_rain_frog", "mk_beast", "mk_frog", "myeong_shadow", "noryang_lantern",
	"noryang_ninja", "ny_twin_blade", "silla_elite_captain", "silla_wae_spear_cpt", "tsushima_ronin", "yodong_elite_captain", "yodong_rider"]

## 어느 적도 쓰지 않는 시트.
const UNUSED := ["cc2_wasp", "shield_wa_56", "shield_wa_69"]

## 무대에 안 나오는 적만 구운 그림으로 쓰는 시트 (정예는 3D).
const OFF_STAGE := {"myeong_ronin": "myeong_ronin"}


func _turned() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(JOBS):
		if not f.ends_with(".json"):
			continue
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JOBS + f))
		for a: Dictionary in job.get("anims", []):
			if String(a["key"]).begins_with("attack") and absf(wrapf(float(a.get("yaw", 0.0)), -180.0, 180.0)) >= 90.0:
				out.append(String(job["name"]))
				break
	return out


## 시트 → 그 시트를 쓰는 적 번호들.
func _users() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(ENEMIES):
		if not f.ends_with(".tres"):
			continue
		var text := FileAccess.get_file_as_string(ENEMIES + f)
		var at := text.find("res://assets/sprites/")
		if at < 0:
			continue
		var sheet := text.substr(at + 21).get_slice("/", 0)
		out.get_or_add(sheet, []).append(f.get_basename())
	return out


func test_turned_attacks_are_on_the_seen_list() -> void:
	var turned := _turned()
	assert_int(turned.size()).is_greater(0)  # 일감을 실제로 읽었다
	for n in turned:
		assert_bool(n in SEEN or n in ONLY_3D or n in UNUSED or OFF_STAGE.has(n)).override_failure_message(
			n + ": 공격을 반 바퀴 돌려 굽는다. 여덟 방향에서 얼굴·발끝이 걷기와 같은 쪽인지 보고 목록에 적을 것").is_true()


func test_listed_sheets_are_still_unseen() -> void:
	var users := _users()
	for n: String in ONLY_3D:
		for id: String in users.get(n, []):
			assert_bool(FileAccess.file_exists("res://data/live3d/%s.tres" % id)).override_failure_message(
				"%s: 구운 그림으로 나오면 등을 보이고 친다 (%s)" % [id, n]).is_true()
	for n: String in UNUSED:
		assert_array(users.get(n, [])).override_failure_message(n + ": 이제 쓰는 시트").is_empty()
	for n: String in OFF_STAGE:
		for f in DirAccess.get_files_at("res://data/stages/"):
			assert_bool(FileAccess.get_file_as_string("res://data/stages/" + f).contains("/%s.tres" % OFF_STAGE[n])).override_failure_message(
				"%s: 무대에 나온다 (%s)" % [OFF_STAGE[n], f]).is_false()


## 검은 자객은 뒤로 돌아간 다음의 찌르기(follow_up)에 칸을 적었다: 칼을 내민 칸이 맞는 순간에.
func test_dark_ninja_thrust_has_its_own_cells() -> void:
	var d: EnemyData = load("res://data/enemies/myeong_dark_ninja.tres")
	assert_int(d.attack.follow_up.strike_cell).is_equal(4)
	assert_int(d.attack.follow_up.peak_cell).is_equal(2)


## 무기 끝(탄·번쩍임이 나가는 자리)은 몸 가운데보다 겨눈 쪽: 공격 줄을 돌리며 뒤로 찾은 값을 그대로 두면 등 뒤에서 번쩍인다.
func test_shot_leaves_from_the_front() -> void:
	for n: String in ["tsushima_wako_a", "tsushima_wako_c", "myeong_skull_ninja", "cc2_frog", "silla_wae_shield", "silla_wae_soldier", "silla_wae_heavy", "yodong_shield",
			"myeong_dark_ninja", "noryang_assassin", "cc2_insect"]:
		var s := load("res://assets/sprites/%s/%s.tres" % [n, n]) as SpriteSheetSet
		var left := s.tip("attack", 4, 4).x
		var right := s.tip("attack", 0, 4).x
		assert_float(right).override_failure_message("%s: 오른쪽을 치는데 무기 끝이 뒤 (%.0f, 왼쪽 %.0f)" % [n, right, left]).is_greater(left + 10.0)


## 3D 총병 중장 둘 (12-13부터 등을 보이고 쏘았다): 원본이 옆·뒤로 쏘는 동작이라 "turn"으로 돌린다. 쏘는 순간 얼굴이 앞(+Z)을 본다.
func test_gun_captains_face_forward_in_3d() -> void:
	for id: String in ["waegun_gunner_captain", "my_gun_leader"]:
		var d: Live3DHeroData = load("res://data/live3d/%s.tres" % id)
		var model: Node3D = auto_free((load(d.model_path) as PackedScene).instantiate())
		add_child(model)
		var lib := Lib.get_or_build(d, model, {})
		var ap := AnimationPlayer.new()
		model.add_child(ap)
		ap.root_node = ap.get_path_to(model)
		ap.add_animation_library(&"", lib)
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for key: String in ["attack", "l1_attack"]:
			ap.play(key)
			ap.seek(lib.get_animation(key).length * 0.6, true)
			ap.pause()
			var at := func(bone: String) -> Vector3:
				return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin
			var face: Vector3 = at.call("headfront") - at.call("Head")
			assert_float(Vector2(face.x, face.z).normalized().y).override_failure_message("%s %s: 얼굴이 뒤를 본다" % [id, key]).is_greater(0.7)


func test_slicer_turns_only_the_root() -> void:
	var a := Animation.new()
	a.length = 1.0
	for bone in ["Hips", "Head"]:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath("S:" + bone))
		a.rotation_track_insert_key(t, 0.0, Quaternion.IDENTITY)
	var s := ClipSlicer.slice(a, Vector2(0.0, 1.0), 1.0, false, ^"S:Hips", Vector3.ZERO, [], [], 180.0)
	assert_vector(s.rotation_track_interpolate(0, 0.5) * Vector3(0, 0, 1)).is_equal_approx(Vector3(0, 0, -1), Vector3.ONE * 0.001)
	assert_vector(s.rotation_track_interpolate(1, 0.5) * Vector3(0, 0, 1)).is_equal_approx(Vector3(0, 0, 1), Vector3.ONE * 0.001)
