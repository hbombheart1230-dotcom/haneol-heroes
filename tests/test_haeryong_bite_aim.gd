extends GdUnitTestSuite
## 해룡참 무는 용 (32, 메인 12-26): 과녁이 위·아래·왼쪽·오른쪽일 때 머리 끝(이빨)이 과녁 몸 안에 들어가고, 어긋남이 20px 안인지.
## 머리 방향 = 용 길의 방향 (그림이 뒤집히는 왼쪽도 같은 길), 끝 뒤에도 바깥으로 곧게.

const FROM := Vector2(300, 600)
const BODY := 60.0


func _tip(target: Vector2, past_end := 1.0) -> Array:
	var d := HaeryongForms.bite_data()
	var plan := HaeryongForms.bite_plan(d, 0, FROM, target, BODY)
	var dir := (target - FROM).normalized()
	var fx := InkDragonFx.new()
	fx.data = d
	fx.dir = dir
	fx.reach = plan["reach"]
	fx.half = deg_to_rad(HaeryongForms.BITE_ARC_DEG) * 0.5
	fx.side = InkDragonFx.sweep_side(dir, fx.half)
	var p := past_end
	var neck := fx.point(p)
	var tan := (fx.point(p + 0.01) - fx.point(p - 0.01)).normalized()
	var tip := FROM + neck + tan * float(plan["head_len"])
	var lateral := absf((tip - FROM).cross(dir))
	var inside := tip.distance_to(target)
	fx.free()
	return [lateral, inside, tan.dot(dir)]


func test_tooth_lands_inside_the_target_in_four_directions() -> void:
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]:
		var r := _tip(FROM + dir * 220.0)
		assert_float(r[0]).override_failure_message("옆 어긋남 %s" % dir).is_less(20.0)
		assert_float(r[1]).override_failure_message("이빨이 몸 밖 %s" % dir).is_less(BODY)
		assert_float(r[2]).override_failure_message("머리가 과녁을 안 봄 %s" % dir).is_greater(0.99)


func test_head_keeps_pointing_after_the_end() -> void:
	for dir in [Vector2.LEFT, Vector2.RIGHT]:
		var r := _tip(FROM + dir * 220.0, 1.2)  # 닿은 뒤 머무는 동안
		assert_float(r[2]).override_failure_message("끝 뒤에 옆으로 누움 %s" % dir).is_greater(0.99)
