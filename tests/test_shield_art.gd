extends GdUnitTestSuite
## 방패병 구운 그림 (tools/bake/make_shield_jobs.py): 동작 칸이 다 있고, 세워 두는 방패는 한 방향 한 칸. 방패 자리 계산.

const GRUNTS := ["shield_wa_56", "shield_wa_69", "shield_north"]
const KEYS := ["idle", "run", "attack", "guard", "break", "hit", "down", "death"]


func _sheet(id: String) -> SpriteSheetSet:
	return load("res://assets/sprites/%s/%s.tres" % [id, id]) as SpriteSheetSet


func test_shield_grunts_have_every_clip() -> void:
	for id in GRUNTS:
		var s := _sheet(id)
		assert_object(s).override_failure_message(id).is_not_null()
		for key in KEYS:
			assert_bool(s.has_anim(key)).override_failure_message("%s %s" % [id, key]).is_true()


func test_standing_shield_is_one_front_frame() -> void:
	var s := _sheet("silla_wood_shield_kk")
	assert_int(s.directions).is_equal(1)
	assert_int(s.textures[0].get_height()).is_equal(s.frame_size)
	assert_int(s.textures[0].get_width()).is_equal(s.frame_size)


func test_shield_pushes_out_and_falls() -> void:
	var hold := ShieldProp.offsets("hold", 0.5, 0.4, 1.0)
	assert_float(ShieldProp.offsets("push", 0.5, 0.4, 1.0).x).is_greater(hold.x + 0.3)
	assert_float(ShieldProp.offsets("push", 0.0, 0.4, 1.0).x).is_equal_approx(hold.x, 0.001)
	var broke := ShieldProp.offsets("break", 1.0, 0.4, 1.0)
	assert_float(broke.y).is_less(hold.y)
	assert_float(broke.z).is_greater(1.0)
