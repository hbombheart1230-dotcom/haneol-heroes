extends GdUnitTestSuite
## 방패병 구운 그림 (tools/bake/make_shield_jobs.py): 동작 칸이 다 있고, 방패 자리 계산.

const GRUNTS := ["shield_wa_56", "shield_wa_69", "shield_north", "shield_biryeo"]
const KEYS := ["idle", "run", "attack", "guard", "break", "hit", "death"]
## 방패병은 넘어지지 않아(슈퍼아머·무게 등급 넘어짐 없음) 쓰는 방패병 시트엔 down을 싣지 않는다 (test_sprites 안 넘어지는 적 규칙). 안 쓰는 69판은 굽힌 그대로.
const NO_DOWN := ["shield_wa_56", "shield_north", "shield_biryeo"]


func _sheet(id: String) -> SpriteSheetSet:
	return load("res://assets/sprites/%s/%s.tres" % [id, id]) as SpriteSheetSet


func test_shield_grunts_have_every_clip() -> void:
	for id in GRUNTS:
		var s := _sheet(id)
		assert_object(s).override_failure_message(id).is_not_null()
		for key in KEYS:
			assert_bool(s.has_anim(key)).override_failure_message("%s %s" % [id, key]).is_true()
		assert_bool(s.has_anim("down")).override_failure_message("%s down" % id).is_equal(not NO_DOWN.has(id))


func test_shield_pushes_out_and_falls() -> void:
	var hold := ShieldProp.offsets("hold", 0.5, 0.4, 1.0)
	assert_float(ShieldProp.offsets("push", 0.5, 0.4, 1.0).x).is_greater(hold.x + 0.3)
	assert_float(ShieldProp.offsets("push", 0.0, 0.4, 1.0).x).is_equal_approx(hold.x, 0.001)
	var broke := ShieldProp.offsets("break", 1.0, 0.4, 1.0)
	assert_float(broke.y).is_less(hold.y)
	assert_float(broke.z).is_greater(1.0)
