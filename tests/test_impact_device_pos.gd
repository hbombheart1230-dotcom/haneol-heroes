extends GdUnitTestSuite
## 그림만 옮겨도 무대 장치(화약통 등)는 예전 자리를 친다 (검토 12-09: 순신 울돌목 소용돌이 앞으로 옮김).

var _got: Array = []


func _on(element: StringName, pos: Vector2, radius: float) -> void:
	_got.append([element, pos, radius])


func after_test() -> void:
	ElementEvents.unlisten(_on)
	_got.clear()


func test_device_pos_overrides_picture_pos() -> void:
	ElementEvents.listen(_on)
	var ctx := SkillContext.new()
	ctx.impact(Vector2(100, 0), Vector2.RIGHT, 30.0, -1.0, Vector2(60, 0), 50.0)
	assert_int(_got.size()).is_equal(1)
	assert_vector(_got[0][1]).is_equal(Vector2(60, 0))
	assert_float(_got[0][2]).is_equal(50.0)


func test_without_device_pos_uses_picture_pos() -> void:
	ElementEvents.listen(_on)
	var ctx := SkillContext.new()
	ctx.impact(Vector2(100, 0), Vector2.RIGHT, 30.0)
	assert_vector(_got[0][1]).is_equal(Vector2(100, 0))
	assert_float(_got[0][2]).is_equal(30.0)


func test_yi_counter_devices_keep_the_old_reach() -> void:
	var h := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var c := h.kit.counter as CounterSlashSkill
	assert_float(c.impact_ahead).is_equal_approx(0.62, 0.001)
	assert_float(c.impact_fit).is_equal_approx(0.4, 0.001)
	assert_float(c.vfx_ahead).is_equal_approx(0.68, 0.001)  # 그림만 적 자리 쪽으로 (안 D 12-15, Gemini "3단계 소용돌이가 적과 어긋남"); 장치는 impact_ahead 그대로
