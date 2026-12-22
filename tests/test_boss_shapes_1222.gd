extends GdUnitTestSuite
## 12-22 대장 부채 몫 줄이기 (사용자 OK, 빌드 23): 부채(CONE)였던 칸을 있는 꼴(돌진 띠·찌르기 띠·넓은 부채)로.
## 칸마다 꼴·크기·예고·몸 동작 클립을 박고, 박자(예고 + max(회복, 틈 또는 쿨))는 바꾸기 전과 같은지 본다 (피해 그대로).


static func _boss(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


static func _has_clip(id: String, key: StringName) -> bool:
	var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
	return d != null and d.clip(String(key)).has("strike_i")


## 이 공격 한 번 몫 (test_boss_tempo_ratio._beat과 같은 셈).
static func _beat(a: EnemyAttackData) -> float:
	return a.windup + maxf(a.recovery, a.follow_gap if a.follow_up else a.cooldown)


func _band(a: EnemyAttackData, kind: EnemyAttackData.Kind, length: float, width: float, windup: float) -> void:
	assert_int(int(a.kind)).is_equal(int(kind))
	assert_float(a.length).is_equal_approx(length, 0.01)
	assert_float(a.width).is_equal_approx(width, 0.01)
	assert_float(a.windup).is_equal_approx(windup, 0.001)


## 묵포공: 할퀴기 둘째 타·그 피함 읽기·도토리 벼락 뒤 첫 타 → 덮치기 돌진 띠 300×110 예고 .70 (l_leap).
func test_mukpo_claw_second_hit_is_a_pounce_band() -> void:
	var d := _boss("mukpodo_squirrel")
	var claw: EnemyAttackData = d.patterns[0]
	assert_str(claw.move_name).is_equal("앞발 할퀴기")
	assert_int(int(claw.kind)).is_equal(int(EnemyAttackData.Kind.CONE))  # 첫 타는 부채 그대로
	var b := claw.follow_up
	var read: EnemyAttackData = b.level_up.follow_by_level[1]
	var acorn: EnemyAttackData = d.patterns[2]
	assert_str(acorn.move_name).is_equal("도토리 벼락")
	var lead := acorn.follow_up
	for a: EnemyAttackData in [b, read, lead]:
		_band(a, EnemyAttackData.Kind.CHARGE, 300.0, 110.0, 0.7)
		assert_str(String(a.live_anim)).is_equal("l_leap")
		assert_int(a.damage).is_equal(20)
		assert_bool(d.sprite_sheet.has_anim(a.anim)).is_true()
	assert_bool(_has_clip("mukpodo_squirrel", &"l_leap")).is_true()
	assert_object(lead.follow_up).is_same(b)  # 도토리 → 덮치기 → 덮치기 (할퀴기 첫 타 자리를 덮치기로)
	# 박자: 할퀴기 → 둘째 타 1.20초, 사슬 합 3.65초 / 도토리 사슬 4.95초 (예고 .85 → .70을 틈으로 돌려줌)
	assert_float(maxf(claw.recovery, claw.follow_gap) + b.windup).is_equal_approx(1.2, 0.001)
	assert_float(_beat(claw) + _beat(b)).is_equal_approx(3.65, 0.001)
	assert_float(maxf(acorn.recovery, acorn.follow_gap) + lead.windup).is_equal_approx(1.25, 0.001)
	assert_float(_beat(acorn) + _beat(lead) + _beat(b)).is_equal_approx(4.95, 0.001)


## 갈로한: 말 위 활 세 발 뒤 좁은 부채 28°/640 → 찌르기 띠(화살 줄) 640×90 예고 .65 (클립 그대로 l1_attack2).
## 활 → 둘째 타 틈은 이미 바닥(.30)이라 +.05, 사슬 합은 둘째 타 쿨 2.20 → 2.15로 그대로.
func test_galohan_bow_follow_is_a_thrust_band() -> void:
	var d := _boss("boss_general")
	for list: Array in [d.patterns, (d.phases[0] as BossPhaseData).patterns, (d.phases[1] as BossPhaseData).patterns]:
		var bow: EnemyAttackData = null
		for a: EnemyAttackData in list:
			if a.kind == EnemyAttackData.Kind.SHOOT:
				bow = a
		assert_object(bow).is_not_null()
		var b2 := bow.follow_up
		_band(b2, EnemyAttackData.Kind.THRUST, 640.0, 90.0, 0.65)
		assert_str(String(b2.live_anim)).is_equal("l1_attack2")
		assert_int(b2.damage).is_equal(12)
		assert_bool(d.sprite_sheet.has_anim(b2.anim)).is_true()
		assert_object(b2.follow_up).is_null()
		assert_float(_beat(bow) + _beat(b2)).is_equal_approx(0.8 + 0.3 + 0.6 + 2.2, 0.001)
	assert_bool(_has_clip("boss_general", &"l1_attack2")).is_true()
