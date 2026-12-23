extends GdUnitTestSuite
## 묵포공의 움직이는 것들 (12-23): 벌은 한 줄기로 예고 원 바깥만 돌고, 발톱 네 줄은 부채 판정 안에만 그어진다.

const SQUIRREL := preload("res://data/enemies/mukpodo_squirrel.tres")


func test_bees_circle_outside_the_tell() -> void:
	var b: BeeStream = auto_free(BeeStream.new())
	b.d = BeeStreamData.new()
	b.ring = 120.0 + b.d.clear
	b._vel = Vector2(b.d.speed, 0)
	b._path.append(Vector2.ZERO)
	for i in 90:
		b.lead(1.0 / 60.0)
		if i > 30:
			assert_float(b._head.length()).is_between(121.0, 230.0)
	assert_float(b.trail(200.0).distance_to(b._head)).is_less_equal(200.5)
	assert_float(b.trail(200.0).distance_to(b._head)).is_greater(60.0)  # 뒤처져 줄을 짓는다


func test_claws_stay_in_the_fan() -> void:
	var claw := SQUIRREL.patterns[0]
	assert_str(claw.move_name).is_equal("앞발 할퀴기")
	var c: ClawRake = auto_free(ClawRake.new())
	c.d = ClawRakeData.new()
	c.radius = claw.radius
	c.half = deg_to_rad(claw.angle_degrees) * 0.5
	assert_int(c.d.radii.size()).is_equal(4)
	for i in 4:
		for s in 11:
			var p := c.at(i, s / 10.0)
			assert_float(p.length() + c.d.width * 0.5).is_less_equal(claw.radius + 0.01)
			assert_float(absf(p.angle())).is_less_equal(c.half)


func test_only_the_boss_uses_them() -> void:
	var el: BossElementSet = SQUIRREL.attack_fx.element
	assert_object(el.stream).is_not_null()
	assert_object(el.claws).is_not_null()
	assert_object((load("res://data/vfx/enemy/garden_fx.tres") as EnemyFxSet).element).is_null()  # 정예·중장은 빌려 쓴다: 예전대로
