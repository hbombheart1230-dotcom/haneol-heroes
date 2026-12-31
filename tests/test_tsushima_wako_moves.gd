extends GdUnitTestSuite
## 대마도 왜구 졸병 셋이 서로 다르게 (적 다양화 2묶음, 사용자 12-08 "적들이 다 비슷비슷하다"): 체력·피해는 같고 하는 짓만 다름.
## 누더기 = 배에서 뛰어 덮치기, 삿갓 = 불 단지 던지기 (포물선 + 2초 불 장판), 모래빛 = 그물 던지기 (맞으면 잠깐 느려짐).

const PLAIN := preload("res://data/enemies/tsushima_wako.tres")
const JAR := preload("res://data/enemies/tsushima_wako_a.tres")
const NET := preload("res://data/enemies/tsushima_wako_c.tres")


func test_same_stats_different_moves() -> void:
	for d: EnemyData in [JAR, NET]:
		assert_int(d.max_hp).is_equal(PLAIN.max_hp)
		assert_float(d.move_speed).is_equal(PLAIN.move_speed)  # 던지기는 떼 걸음 그대로 (test_hades_move THROW_RANGE)
		assert_int(d.attack.damage).is_equal(PLAIN.attack.damage)
	assert_bool(PLAIN.group_charge.charge.leap).is_true()  # 누더기 왜구: 평소엔 찌르기, 무리 박자에 함께 뛰어내림 (사용자 12-08)
	assert_int(JAR.attack.kind).is_equal(EnemyAttackData.Kind.SLAM)
	assert_int(NET.attack.kind).is_equal(EnemyAttackData.Kind.SHOOT)


func test_jar_lobs_and_burns() -> void:
	var a := JAR.attack
	assert_object(a.lob).is_not_null()
	assert_float(a.lob.flight).is_less_equal(a.windup)  # 예고 안에 날아와 원이 터질 때 닿음
	assert_object(a.patch).is_not_null()
	assert_float(a.patch.duration).is_equal_approx(2.0, 0.01)
	assert_float(a.patch.hurt_frac).is_greater(0.0)
	assert_bool(a.patch.color.r > 0.8 and a.patch.color.g < 0.3).override_failure_message("불은 인주 빨강이 아님 (빨강은 예고에만)").is_false()
	assert_float(a.windup).is_greater_equal(0.6)


func test_net_slows_briefly() -> void:
	var a := NET.attack
	assert_float(a.hit_slow).is_less(1.0)
	assert_float(a.hit_slow_time).is_equal_approx(0.8, 0.01)
	assert_object(a.shot_look).is_not_null()
	assert_float(a.projectile_range).is_less(500.0)  # 짧게 던짐
	assert_bool(a.projectile_to_edge).is_false()


## 던진 것이 둥근 공이 아니라 밧줄 타래 그림이다 (39).
func test_net_has_a_picture() -> void:
	assert_object(NET.attack.shot_look.art).is_not_null()


## 니이 야타로의 두 비는 떨어지는 모양이 다르다: 쇠뇌는 곧고 짧게, 조명은 비스듬히 길게 (39). 맞는 자리·때는 공격 자료 그대로.
func test_two_rains_fall_differently() -> void:
	var bolt := load("res://data/vfx/hit/rain_bolt.tres") as BossHitData
	var flare := load("res://data/vfx/hit/rain_flare.tres") as BossHitData
	assert_float(absf(bolt.shot_lean)).is_less(0.1)
	assert_float(flare.shot_lean).is_greater(0.7)
	assert_float(flare.shot_tall).is_greater(bolt.shot_tall * 1.8)
