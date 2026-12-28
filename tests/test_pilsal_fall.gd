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


func test_every_wet_patch_has_a_material() -> void:
	for f in DirAccess.get_files_at("res://data/enemies/patch"):
		var g := load("res://data/enemies/patch/" + f.trim_suffix(".remap")) as GroundPatchData
		assert_bool(g.look != null or g.flame != null or g.pool != null).override_failure_message(f).is_true()
	for l in DirAccess.get_files_at("res://data/vfx/patch"):
		assert_float((load("res://data/vfx/patch/" + l.trim_suffix(".remap")) as PatchLookData).ragged).override_failure_message(l).is_less_equal(0.1)


func test_same_material_shares_one_layer_and_empties() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	var look := load("res://data/vfx/patch/mud.tres") as PatchLookData
	var other := load("res://data/vfx/patch/ice.tres") as PatchLookData
	var who: Array[Node2D] = []
	for i in 3:
		var n := Node2D.new()
		host.add_child(n)
		who.append(n)
		PatchFloor.join(host, n, look if i < 2 else other, 100.0)
	var floors := host.get_children().filter(func(n: Node) -> bool: return n is PatchFloor)
	assert_int(floors.size()).is_equal(2)  # 재질마다 한 층
	for n in who:
		n.free()
	await await_idle_frame()
	await await_idle_frame()
	assert_int(host.get_children().filter(func(n: Node) -> bool: return n is PatchFloor and not n.is_queued_for_deletion()).size()).is_equal(0)


func test_lite_patch_keeps_colour_and_edge() -> void:
	var look := load("res://data/vfx/patch/pond.tres") as PatchLookData
	var was: Variant = ProjectSettings.get_setting(PatchLookData.LITE, false)
	ProjectSettings.set_setting(PatchLookData.LITE, true)
	var m := look.material()
	ProjectSettings.set_setting(PatchLookData.LITE, was)
	for k in PatchLookData.LITE_OFF:
		assert_float(m.get_shader_parameter(k)).override_failure_message(k).is_equal(0.0)
	assert_float(m.get_shader_parameter("ragged")).is_equal(look.ragged)
	assert_float(m.get_shader_parameter("cover")).is_equal(look.cover)
	assert_float(look.material().get_shader_parameter("weeds")).is_equal(look.weeds)
