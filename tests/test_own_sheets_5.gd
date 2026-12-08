extends GdUnitTestSuite
## 새 모델 다섯 (12-08): 남의 시트를 빌리던 사냥개·올챙이·요동 방패병·갑옷 사마귀에 제 시트, 먹 사마귀 시트.
## 그림만 바뀌고 수치는 그대로이다 (여기서는 시트 연결과 동작 이름, 흔들기 굽기 계산만 본다).

const SETS := {
	"four_garrisons_hound": "fg_hound",
	"cc_tadpole": "cc_tadpole",
	"yodong_shieldman": "yodong_shield",
	"cc2_mantis": "cc2_armor_mantis",
}
const BASIC := ["idle", "run", "attack", "hit"]


func test_enemies_use_their_own_new_sheet() -> void:
	for id: String in SETS:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_str(e.sprite_sheet.resource_path).override_failure_message(id).is_equal(
			"res://assets/sprites/%s/%s.tres" % [SETS[id], SETS[id]])
		for a: String in BASIC:
			assert_bool(e.sprite_sheet.has_anim(a)).override_failure_message("%s %s" % [id, a]).is_true()


func test_shieldman_sheet_keeps_shield_states() -> void:
	var s := load("res://assets/sprites/yodong_shield/yodong_shield.tres") as SpriteSheetSet
	for a: String in ["guard", "break", "death"]:
		assert_bool(s.has_anim(a)).override_failure_message(a).is_true()


func test_ink_mantis_sheet_exists_for_mukpodo() -> void:
	var s := load("res://assets/sprites/mk_mantis/mk_mantis.tres") as SpriteSheetSet
	for a: String in BASIC:
		assert_bool(s.has_anim(a)).is_true()


func test_wobble_is_rest_at_frame_zero_and_moves_after() -> void:
	var rest := Transform3D(Basis(), Vector3(0, 0.7, 0))
	var cfg := {"yaw": 20.0, "bob": 0.1}
	assert_vector(BakeWobble.transform(rest, cfg, 0, 4).origin).is_equal_approx(rest.origin, Vector3.ONE * 0.001)
	var q := BakeWobble.transform(rest, cfg, 1, 4)  # 한 바퀴 1/4: 가장 크게
	assert_float(q.origin.y).is_equal_approx(0.8, 0.001)
	assert_float(rad_to_deg(q.basis.get_euler().y)).is_equal_approx(20.0, 0.01)


func test_wolf_has_down_fly_and_death() -> void:
	var s := load("res://assets/sprites/fg_hound/fg_hound.tres") as SpriteSheetSet
	for a: String in ["down", "fly", "death"]:  # 크레딧 없이 걷기·뛰기 자세를 눕히고 굴려 구움 (메인 12-08)
		assert_bool(s.has_anim(a)).override_failure_message(a).is_true()


func test_ramp_ends_on_the_value_and_arc_comes_back() -> void:
	var cfg := {"ramp": {"roll": 90.0, "up": -0.25}, "arc": {"pitch": 30.0}}
	var first := BakeWobble.transform(Transform3D(), cfg, 0, 5)
	var last := BakeWobble.transform(Transform3D(), cfg, 4, 5)
	var mid := BakeWobble.transform(Transform3D(), cfg, 2, 5)
	assert_float(rad_to_deg(first.basis.get_euler().z)).is_equal_approx(0.0, 0.01)
	assert_float(rad_to_deg(last.basis.get_euler().z)).is_equal_approx(90.0, 0.01)  # 끝 칸 = 다 누움
	assert_float(last.origin.y).is_equal_approx(-0.25, 0.001)
	assert_float(rad_to_deg(mid.basis.get_euler().x)).is_equal_approx(30.0, 0.01)  # 가운데 칸 = 가장 크게
	assert_float(rad_to_deg(last.basis.get_euler().x)).is_equal_approx(0.0, 0.01)  # 끝 칸 = 돌아옴


func test_wobble_lunge_goes_out_and_back() -> void:
	var cfg := {"lunge": 0.5}
	assert_float(BakeWobble.transform(Transform3D(), cfg, 3, 6).origin.z).is_equal_approx(0.5, 0.001)
	assert_float(BakeWobble.transform(Transform3D(), cfg, 0, 6).origin.z).is_equal_approx(0.0, 0.001)


func test_hold_lies_flat_through_the_middle() -> void:
	assert_float(BakeWobble.hold_curve(0.0)).is_equal_approx(0.0, 0.001)
	assert_float(BakeWobble.hold_curve(0.25)).is_equal_approx(1.0, 0.001)
	assert_float(BakeWobble.hold_curve(0.5)).is_equal_approx(1.0, 0.001)
	assert_float(BakeWobble.hold_curve(1.0)).is_equal_approx(0.0, 0.001)
