extends GdUnitTestSuite
## 지옥 무기 끝 붓빛 (12-25 안, 기본 끔): 바닥이 안 보이는 찌르기·돌진·부채만, 번쩍이는 동안만.


func _attack(kind: int, left: float, mode: int = 2) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.windup = 0.9
	d.damage = 10
	var a := EnemyAttack.new(d)
	a.tell_level = mode
	a.state = EnemyAttack.State.WINDUP
	a._timer = left
	return a


func test_off_by_default_and_the_flash_keeps_its_colour() -> void:
	var ts := TellShowData.get_default()
	assert_bool(ts.tip_stroke).is_false()
	assert_bool(ts.strike_amber).is_false()
	assert_bool(ts.tip_on(_attack(EnemyAttackData.Kind.THRUST, 0.1))).is_false()


func test_amber_starts_strong_and_settles_at_once() -> void:
	var ts := TellShowData.get_default()
	assert_float(ts.amber_at(ts.flash_time)).is_equal_approx(1.0, 0.001)
	assert_float(ts.amber_at(ts.flash_time - 0.12)).is_less(0.5)
	assert_float(ts.amber_at(0.0)).is_equal_approx(ts.strike_settle, 0.01)


func test_only_floorless_bands_and_fans_during_the_flash() -> void:
	var ts := TellShowData.get_default().duplicate() as TellShowData
	ts.tip_stroke = true
	var k := EnemyAttackData.Kind
	for kind: int in [k.THRUST, k.CHARGE, k.CONE]:
		assert_bool(ts.tip_on(_attack(kind, 0.3))).is_true()
		assert_bool(ts.tip_on(_attack(kind, 0.4))).is_false()
		for mode in 2:
			assert_bool(ts.tip_on(_attack(kind, 0.1, mode))).is_false()
	for kind: int in [k.SLAM, k.SHOOT, k.PULL]:  # 점·겨눈 줄·바닥이 이미 있다
		assert_bool(ts.tip_on(_attack(kind, 0.1))).is_false()
	assert_float(ts.tip_color.g).is_greater(0.8)  # 빨강 아님
