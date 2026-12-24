extends GdUnitTestSuite
## 오이당이 침을 삼키고 뒤로 넘어짐 (PilsalFallBody)과 바닥 장판 재질 (PatchFloor), 27. 순수 셈과 자료만.


func test_stagger_fits_before_the_break_opens() -> void:
	var d := PilsalFallData.get_default()
	var a := load("res://data/combat/pilsal_answer/oidang_spit.tres") as PilsalAnswerData
	assert_float(d.gulp + d.steps + d.teeter).is_equal_approx(a.lob_gulp, 0.001)  # 비틀거림은 무력화 앞에서 끝난다 (때릴 시간 그대로)
	assert_float(a.lob_gulp).is_between(0.7, 0.9)


func test_pose_runs_on_without_a_jump() -> void:
	var d := PilsalFallData.get_default()
	var all := d.gulp + d.steps + d.teeter
	var last := PilsalFallBody.before(0.0, d)
	var dt := 1.0 / 60.0
	var ready := PilsalFallBody.before(all, d)
	var t := dt
	while t < all + 2.0:
		var p := PilsalFallBody.before(t, d) if t < all else PilsalFallBody.down(t - all, ready, d)
		assert_float(absf(p.angle - last.angle)).override_failure_message("angle %.2f" % t).is_less(0.16)
		assert_float(absf(p.slide - last.slide)).override_failure_message("slide %.2f" % t).is_less(0.07)
		assert_float(absf(p.lift - last.lift)).override_failure_message("lift %.2f" % t).is_less(0.07)
		last = p
		t += dt
	assert_float(ready.slide).is_equal_approx(-d.back_step, 0.001)
	assert_float(PilsalFallBody.rising(1.0, d).angle).is_equal_approx(0.0, 0.001)


func test_back_lands_on_the_ground_and_belly_up() -> void:
	var d := PilsalFallData.get_default()
	var p := PilsalFallBody.down(d.fall, PilsalFallBody.before(9.0, d), d)
	assert_float(p.angle).is_equal_approx(PI * 0.5, 0.001)
	assert_float(p.slide).is_equal_approx(0.0, 0.001)  # 발은 제자리로 (맞는 자리에서 멀어지지 않게)
	var at: Transform3D = load("res://scripts/art/live3d/live3d_rig.gd").call("fall_pose", 0.0, Vector4(p.angle, d.back, 0.0, 0.0))
	assert_float((at.basis * Vector3.BACK).y).is_equal_approx(1.0, 0.001)  # 배(+Z)가 위
	assert_float((at * Vector3(0, 1.7, 0)).y).is_equal_approx(d.back, 0.001)  # 머리가 땅에
	assert_float(PilsalFallBody.down(d.fall + d.bounce_time * 0.5, p, d).lift).is_equal_approx(d.bounce, 0.001)


func test_patch_art_ends_where_the_slow_ends() -> void:
	for n: String in ["cc_slime", "cc_slime_blob", "cc_poison_mud", "cc_poison_mud_hell", "cc_pond", "oidang_puddle"]:
		var g := load("res://data/enemies/patch/%s.tres" % n) as GroundPatchData
		assert_object(g.look).override_failure_message(n).is_not_null()
		assert_float(g.look.ragged).override_failure_message(n).is_less_equal(0.1)
		assert_float(g.look.cover).override_failure_message(n).is_less_equal(0.75)  # 바닥 무늬가 비친다
	assert_object((load("res://data/enemies/cc_frog.tres") as EnemyData).aura.field_look).is_not_null()
