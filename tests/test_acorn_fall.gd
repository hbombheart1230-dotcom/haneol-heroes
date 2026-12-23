extends GdUnitTestSuite
## 떨어지는 도토리 (12-23, AcornFall): 판정이 터지는 때 닿고, 튀고 구르다 반드시 멈춘다. 그림일 뿐 자료의 판정·예고는 그대로.

const SQUIRREL := preload("res://data/enemies/mukpodo_squirrel.tres")
const DT := 1.0 / 120.0


func _nut(left: float) -> AcornFall.Nut:
	var d := AcornFallData.new()
	var u := AcornFall.Nut.new()
	u.size = d.big
	u.z = d.height
	u.vz = -(d.height - 0.5 * d.gravity * left * left) / left
	u.kick = Vector2(160, 0)
	return u


func test_lands_on_time_then_bounces_rolls_and_stops() -> void:
	var d := AcornFallData.new()
	var u := _nut(d.fall_time)
	var t := 0.0
	var landed := -1.0
	var top := 0.0
	while not u.still() and t < 6.0:
		if u.step(DT, d):
			landed = t
		elif landed >= 0.0:
			top = maxf(top, u.z)
		t += DT
	assert_float(landed).is_equal_approx(d.fall_time, 0.02)
	assert_float(top).is_between(60.0, 400.0)  # 튄다
	assert_float(u.at.x).is_greater(20.0)  # 옆으로 구른다
	assert_float(t).is_less(6.0)  # 멈춘다
	assert_float(u.axis.length()).is_equal_approx(1.0, 0.001)


func test_rolling_turns_as_far_as_it_goes() -> void:
	var d := AcornFallData.new()
	var u := AcornFall.Nut.new()
	u.touched = true
	u.size = 20.0
	u.vel = Vector2(200, 0)
	u.axis = Vector3(1, 0, 0)  # 가는 쪽으로 누운 도토리 (가로지른 것은 제 축으로만 돈다)
	u.step(DT, d)
	assert_float(u.spin.length() * 20.0 * 0.62).is_equal_approx(u.vel.length(), 0.5)
	assert_float(u.axis.z).is_not_equal(0.0)  # 축이 앞뒤로 넘어간다


func test_data_keeps_the_judgement() -> void:
	var rain: EnemyAttackData = SQUIRREL.patterns.filter(func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.fall != null)[0]
	assert_str(rain.move_name).is_equal("도토리 벼락")
	assert_int(rain.marks.count).is_equal(3)
	assert_float(rain.marks.radius).is_equal(70.0)
	assert_float(rain.marks.strike_delay).is_equal(1.2)
	assert_float(rain.marks.fall.fall_time).is_less(rain.marks.strike_delay)


func test_no_acorns_in_simulation() -> void:
	var was := GameTime.clock
	GameTime.clock = func() -> float: return 1.0
	assert_object(AcornFall.attach(auto_free(BossMark.new()))).is_null()
	GameTime.clock = was
