extends GdUnitTestSuite
## 이어치기 난이도 문 (EnemyAttackData.follow_min_level, BossLevels): 보통에선 이어치기를 떼고 때릴 틈(solo_recovery)을,
## 어려움부터는 원래 이어치기 그대로 (규칙 build/plan/boss_difficulty_tools_12-04.md — 이어치기는 어려움 수단, 노량 시마즈 12-05).

const SHIMAZU := "res://data/enemies/noryang_shimazu.tres"


func _boss(min_level: int) -> EnemyData:
	var tail := EnemyAttackData.new()
	tail.kind = EnemyAttackData.Kind.SLAM
	var head := EnemyAttackData.new()
	head.kind = EnemyAttackData.Kind.CONE
	head.recovery = 0.35
	head.follow_up = tail
	head.follow_min_level = min_level
	head.solo_recovery = 1.0
	var e := EnemyData.new()
	e.patterns = [head] as Array[EnemyAttackData]
	return e


func test_normal_drops_the_chain_and_leaves_a_gap() -> void:
	var e := _boss(1)
	var n := BossLevels.apply(e, 0)
	assert_object(n).is_not_same(e)
	assert_object(n.patterns[0].follow_up).is_null()
	assert_float(n.patterns[0].recovery).is_equal(1.0)
	assert_object(e.patterns[0].follow_up).is_not_null()  # 원본은 그대로
	assert_float(e.patterns[0].recovery).is_equal(0.35)


func test_hard_and_hell_keep_the_chain() -> void:
	var e := _boss(1)
	for lv in [1, 2]:
		var h := BossLevels.apply(e, lv)
		assert_object(h.patterns[0].follow_up).is_not_null()
		assert_float(h.patterns[0].recovery).is_equal(0.35)


func test_no_gate_keeps_the_same_data_on_normal() -> void:
	var e := _boss(0)
	assert_object(BossLevels.apply(e, 0)).is_same(e)


func _cut_slam_pairs(b: EnemyData) -> int:
	var n := 0
	for ph: BossPhaseData in b.phases:
		for a: EnemyAttackData in ph.patterns:
			var x := a
			while x:
				var y := x.follow_up
				if y and ((x.kind == EnemyAttackData.Kind.CONE and y.kind == EnemyAttackData.Kind.SLAM)
						or (x.kind == EnemyAttackData.Kind.SLAM and y.kind == EnemyAttackData.Kind.CONE)):
					n += 1
				x = y
	return n


func test_shimazu_cut_and_slam_stand_alone_on_normal_only() -> void:
	var src := UnframedBoss.of(load(SHIMAZU) as EnemyData)  # 보통 이어치기 문 공용 규칙 (시마즈 보스 틀은 read_level 1로 보통에도 이어침, test_boss_frame_levers)
	assert_int(_cut_slam_pairs(BossLevels.apply(src, 0))).override_failure_message("보통에 가르기↔내려찍기 이어치기가 남음").is_equal(0)
	assert_int(_cut_slam_pairs(BossLevels.apply(src, 1))).override_failure_message("어려움에 가르기↔내려찍기 이어치기가 없음").is_greater(0)
