extends GdUnitTestSuite
## 갈다합 기술 4개 (메인 12-13 북방2, 본보기 와키자카): ① 도끼 휘두르기 (부채꼴) · ② 갈고리 창 (직선 당기기) ·
## ③ 도끼 내려찍기 (원, 간판 작은 이름표) · ④ 활 고리를 조여라 (필살, 고리). 단계 66·33%는 같은 셋 (2단계부터 ③에 1타),
## 대장별 틀 frame_gyeongbok, 광폭 밀기 없음, 어려움·지옥은 뽑기 셋 (왕복 돌진·먼 돌진·돌진 내려찍기) +1·+2.

const BOSS := "res://data/enemies/jurchen_chieftain.tres"


func _d() -> EnemyData:
	return load(BOSS) as EnemyData


func _ids(list: Array) -> Array:
	return list.map(func(a: EnemyAttackData) -> String: return a.resource_scene_unique_id)


func test_three_skills_plus_pilsal_with_distinct_shapes() -> void:
	var d := _d()
	assert_array(_ids(d.patterns)).contains_exactly(["Ju_swing", "Ju_hook", "Ju_slam"])
	var kinds := d.patterns.map(func(a: EnemyAttackData) -> int: return int(a.kind))
	assert_array(kinds).contains_exactly([int(EnemyAttackData.Kind.CONE), int(EnemyAttackData.Kind.PULL), int(EnemyAttackData.Kind.SLAM)])
	var beat := d.boss_feel.big_beat
	assert_str(beat.label).is_equal("활 고리를 조여라!")
	assert_object(beat.attack.marks).is_not_null()  # 영웅 둘레 고리 (BossMark AROUND)
	assert_int(beat.attack.marks.place).is_equal(BossMarkData.Place.AROUND)


func test_names_only_signature_is_ranked() -> void:
	var d := _d()
	for a: EnemyAttackData in d.patterns:
		assert_str(a.move_name).override_failure_message(a.resource_scene_unique_id).is_not_empty()
		var sig := a.resource_scene_unique_id == "Ju_slam"
		assert_int(a.move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE if sig else EnemyAttackData.MoveRank.NONE)
	var slam: EnemyAttackData = d.patterns[2]
	assert_float(slam.reuse_after).is_greater(0.0)  # 간판이 한 판 내내 되풀이되지 않게 (와키 군기 10~14번 교훈)
	assert_bool(slam.counter_cue).is_true()


func test_phases_keep_the_same_three_and_summons() -> void:
	var d := _d()
	assert_int(d.phases.size()).is_equal(2)
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		var names := ph.patterns.map(func(a: EnemyAttackData) -> String: return a.move_name)
		assert_array(names).contains_exactly(["도끼 휘두르기", "갈고리 창", "도끼 내려찍기"])
	for ph: BossPhaseData in d.phases:
		assert_int(ph.summon.size()).is_greater(0)  # 부하는 계속 몰려옴 (메모리: 우두머리 부하)
	var slam2: EnemyAttackData = d.phases[0].patterns[2]
	assert_object(slam2.follow_up).is_not_null()  # 2단계부터 ③에 1타
	assert_int(slam2.follow_up.kind).is_equal(EnemyAttackData.Kind.SLAM)


func test_frame_frenzy_and_draws() -> void:
	var d := _d()
	var f := d.boss_feel
	assert_str(f.frame.resource_path).is_equal("res://data/combat/frame_gyeongbok.tres")
	assert_object(f.frame.calls).is_null()
	assert_object(f.frame.flag).is_null()
	assert_int(f.frame.read_level).is_equal(0)  # 보통은 읽지 않음
	assert_object(f.frenzy_push).is_null()
	assert_int(f.frenzy_pull.kind).is_equal(EnemyAttackData.Kind.PULL)
	assert_object(f.smarts_follow).is_null()  # 어려움·지옥 더함은 뽑기뿐 (와키와 같음)
	var pool := f.draw_pool
	var names := pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["왕복 돌진", "먼 돌진", "돌진 내려찍기"])
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 1)).is_equal(1)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)
