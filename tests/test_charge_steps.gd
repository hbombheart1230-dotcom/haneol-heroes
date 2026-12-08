extends GdUnitTestSuite
## 기 모으기 칸·단계 피해 (사용자 12-08 '응 추천대로'): 배율은 한 번만, 뒤 물결 비율은 다시 키우지 않는다, 먹 독은 끝 멈춤 없이.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
## 예전 해일 물결 (12-08 칼바람 뒤로는 원정 도움 순신만 씀). 물결·조준 길 규칙은 이것으로 잰다.
const WAVE := preload("res://data/heroes/yi_sun_sin_haeil_wave.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")


func test_back_ratio_not_rescaled() -> void:
	var d := WAVE as HaeilSkill
	var s := TapCombo.scaled_def(d, 2.0) as HaeilSkill
	assert_float(s.back_hit_ratio).is_equal_approx(d.back_hit_ratio, 0.0001)  # 앞 물결만 커지고 뒤 비율은 그대로
	assert_int(s.max_damage).is_equal(roundi(d.max_damage * 2.0))


func test_fill_and_growth_multiply_once() -> void:
	var cs := YI.kit.charge.charge_scaling
	assert_float(cs.damage_mult(0.0, 0)).is_equal_approx(cs.fill_damage[0] * cs.growth_damage[0], 0.0001)
	assert_float(cs.damage_mult(1.0, 0)).is_equal_approx(cs.fill_damage[3] * cs.growth_damage[0], 0.0001)


func test_empty_tables_keep_old() -> void:
	var cs := ChargeScaling.new()
	assert_float(cs.damage_mult(1.0, 9)).is_equal(1.0)


func test_ink_mark_ends_quiet() -> void:
	var z := DamageZone.new()
	assert_bool(z.quiet_end).is_false()  # 다른 영역은 예전처럼 마지막 큰 한 번
	assert_int((SA.kit.charge as CanvasSkill).mark_damage).is_greater(0)
	z.free()


func test_spread_bolts_fill_and_end_on_nearest() -> void:
	var ens: Array[Enemy] = []
	for i in 3:
		ens.append(Enemy.new())
	var spots := LightningSkill.bolt_spots(ens, 10, Vector2.ZERO, 400.0)
	assert_int(spots.size()).is_equal(10)  # 적 수에 묶이지 않음
	assert_object(spots[9]).is_same(ens[0])  # 끝 큰 벼락은 가장 가까운 적
	var ground := 0
	for s in spots:
		if s is Vector2:
			ground += 1
			assert_float((s as Vector2).length()).is_less_equal(400.0)  # 둘레 안 바닥
	assert_int(ground).is_equal(7)
	for e in ens:
		e.free()


func test_spread_bolts_few_bolts_pick_evenly() -> void:
	var ens: Array[Enemy] = []
	for i in 6:
		ens.append(Enemy.new())
	var spots := LightningSkill.bolt_spots(ens, 3, Vector2.ZERO, 400.0)
	assert_int(spots.size()).is_equal(3)
	assert_object(spots[2]).is_same(ens[0])
	assert_object(spots[0]).is_same(ens[4])  # 먼 쪽까지 고르게 (0·2·4)
	for e in ens:
		e.free()
