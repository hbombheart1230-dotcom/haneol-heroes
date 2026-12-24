extends GdUnitTestSuite
## 갈다합 기술 4개 (메인 12-13 북방2, 본보기 와키자카): ① 도끼 휘두르기 (부채꼴) · ② 사냥 고리 (간판, 12-14 갈고리 창 대신 —
## 와키 갈고리와 같은 수였음: 영웅 자리 원 + 둘레 화살 고리, 고리는 늦게) · ③ 도끼 내려찍기 (원) · ④ 활 고리를 조여라 (필살, 고리).
## 갈고리 창은 어려움+ 버릇 읽기(멀리 서 있기 벌)에만 남음. 단계 66·33%는 같은 셋 (2단계부터 ③에 1타),
## 대장별 틀 frame_gyeongbok, 광폭 밀기 없음, 어려움·지옥은 뽑기 셋 (목책 세우기·먼 돌진·돌진 내려찍기) +1·+2.

const BOSS := "res://data/enemies/jurchen_chieftain.tres"


func _d() -> EnemyData:
	return load(BOSS) as EnemyData


func _ids(list: Array) -> Array:
	return list.map(func(a: EnemyAttackData) -> String: return a.resource_scene_unique_id)


func test_three_skills_plus_pilsal_with_distinct_shapes() -> void:
	var d := _d()
	assert_array(_ids(d.patterns)).contains_exactly(["Ju_swing", "Ju_ring", "Ju_slam"])
	var kinds := d.patterns.map(func(a: EnemyAttackData) -> int: return int(a.kind))
	assert_array(kinds).contains_exactly([int(EnemyAttackData.Kind.THRUST), int(EnemyAttackData.Kind.SLAM), int(EnemyAttackData.Kind.SLAM)])
	var swing: EnemyAttackData = d.patterns[0]  # 12-24: 내려 찍는 띠 → 피하면 가로 띠, 끝에 큰 빈틈
	assert_bool(swing.follow_if_evaded).is_true()
	assert_bool(swing.follow_up.swept()).is_true()
	assert_float(swing.follow_up.recovery).is_greater_equal(1.5)
	assert_float(swing.track.lock).is_greater_equal(0.45)
	var beat := d.boss_feel.big_beat
	assert_str(beat.label).is_equal("활 고리를 조여라!")
	assert_object(beat.attack.marks).is_not_null()  # 영웅 둘레 고리 (BossMark AROUND)
	assert_int(beat.attack.marks.place).is_equal(BossMarkData.Place.AROUND)


func test_names_only_signature_is_ranked() -> void:
	var d := _d()
	for a: EnemyAttackData in d.patterns:
		assert_str(a.move_name).override_failure_message(a.resource_scene_unique_id).is_not_empty()
		var sig := a.resource_scene_unique_id == "Ju_ring"
		assert_int(a.move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE if sig else EnemyAttackData.MoveRank.NONE)
	var slam: EnemyAttackData = d.patterns[2]
	assert_float(slam.reuse_after).is_greater(0.0)  # 큰 수가 한 판 내내 되풀이되지 않게 (와키 군기 10~14번 교훈)
	assert_bool(slam.counter_cue).is_true()
	var ring: EnemyAttackData = d.patterns[1]  # 사냥 고리: 가운데 원이 먼저, 둘레 화살은 늦게 (가운데서 내닫아 나가면 고리에 걸림)
	assert_object(ring.marks).is_not_null()
	assert_int(int(ring.marks.place)).is_equal(int(BossMarkData.Place.AROUND))
	assert_float(ring.marks.spread).is_greater(ring.radius + ring.marks.radius)  # 원과 고리 사이 빈 띠 = 안전 자리
	assert_float(ring.marks.strike_delay).is_greater(0.0)
	var gap := TAU * ring.marks.spread / ring.marks.count - 2.0 * ring.marks.radius
	assert_float(gap).is_greater_equal(60.0)  # 화살 사이 틈


func test_phases_keep_the_same_three_and_summons() -> void:
	var d := _d()
	assert_int(d.phases.size()).is_equal(2)
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		var names := ph.patterns.map(func(a: EnemyAttackData) -> String: return a.move_name)
		assert_array(names).contains_exactly(["도끼 휘두르기", "사냥 고리", "도끼 내려찍기"])
	for ph: BossPhaseData in d.phases:
		assert_int(ph.summon.size()).is_greater(0)  # 부하는 계속 몰려옴 (메모리: 우두머리 부하)
	var slam2: EnemyAttackData = d.phases[0].patterns[2]
	assert_object(slam2.follow_up).is_not_null()  # 2단계부터 ③에 1타
	assert_int(slam2.follow_up.kind).is_equal(EnemyAttackData.Kind.SLAM)


func test_frame_frenzy_and_draws() -> void:
	var d := _d()
	var f := d.boss_feel
	assert_str(f.frame.resource_path).is_equal("res://data/combat/frame_gyeongbok.tres")
	assert_object(f.frame.flag).is_null()
	# 틀 복사 함정 (rollout 노트): 군기 없음 → 세운 것(판자·목책)이 군기 취급 아님, 필살 띠는 단계 0.66·0.33·등장 0.7·광폭 0.5와 안 겹침
	assert_float(f.frame.guard_mult).is_greater_equal(1.0)
	assert_float(f.frame.plant_scale).is_equal(1.0)
	for line in f.frame.pilsal_lines:
		for other in [0.66, 0.33, 0.7, 0.5, 0.15]:
			assert_float(absf(line - other)).override_failure_message("필살 띠 %.2f" % line).is_greater(0.04)
	# 부르기 (표 2): 70% 용사, 광폭 명궁, 근접 무리에 장사
	var c := f.frame.calls
	assert_str(String(c.groggy_melee.id)).is_equal("jurchen_soldier")
	assert_str(String(c.melee_mix.id)).is_equal("jurchen_heavy")
	assert_float(c.entrance_hp).is_equal(0.7)
	assert_bool(c.entrance_elite).is_true()  # 용사 (실제로 오는 중장은 test_mid_call_order, 12-24)
	assert_int(c.frenzy_mid_slot).is_equal(0)  # 정예를 뺀 무리 0째 = 명궁
	# 큰 한 방은 ③(과 뽑기 돌진)만: ① 휘두르기·② 사냥 고리는 작은 수
	assert_bool(BigHit.is_big(d.patterns[0])).is_false()
	assert_bool(BigHit.is_big(d.patterns[1])).is_false()
	assert_bool(BigHit.is_big(d.patterns[2])).is_true()
	assert_int(f.frame.read_level).is_equal(1)  # 12-14 사용자 "다 옮기고": 와키 틀 장치 (큰 수·내닫기 읽기)를 11명에게, 군기·막힘만 와키 고유
	assert_object(f.frenzy_push).is_null()
	assert_int(f.frenzy_pull.kind).is_equal(EnemyAttackData.Kind.PULL)
	assert_object(f.smarts_follow).is_null()  # 어려움·지옥 더함은 뽑기뿐 (와키와 같음)
	var pool := f.draw_pool
	var names := pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["목책 세우기", "먼 돌진", "돌진 내려찍기"])  # 왕복 돌진은 광폭 새 기술로 (12-23)
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 1)).is_equal(1)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)


## 뽑기 돌진 둘 (옛 갈다합 돌진을 그대로 옮김): 미끄러져 멈춤 + 길 양옆 목책, 돌진 내려찍기는 이어치기 (검토 49115713365).
func test_drawn_charges_keep_slide_and_path_walls() -> void:
	var pool := _d().boss_feel.draw_pool
	for a: EnemyAttackData in pool.skills.filter(func(x: EnemyAttackData) -> bool: return x.draw_name != "목책 세우기"):
		assert_int(a.kind).override_failure_message(a.draw_name).is_equal(EnemyAttackData.Kind.CHARGE)
		assert_float(a.slide_px).override_failure_message(a.draw_name).is_greater(0.0)
		assert_object(a.path_walls).override_failure_message(a.draw_name).is_not_null()
		assert_float(a.windup).is_greater_equal(0.8)
		var follows := a.draw_name != "먼 돌진"
		assert_bool(a.follow_up != null).override_failure_message(a.draw_name).is_equal(follows)
		if follows:
			assert_float(maxf(a.recovery, a.follow_gap)).is_greater_equal(0.3)  # 다시 피할 틈


func test_hell_phase_is_the_same_three_plus_two_draws() -> void:
	var hell := BossDraw.apply(_d(), 9, -1, 3, 2)
	var last: BossPhaseData = hell.phases[hell.phases.size() - 1]
	var named := last.patterns.filter(func(a: EnemyAttackData) -> bool: return a.move_name != "")
	assert_int(named.size()).is_equal(3)
	assert_int(BossDraw.picks_of(hell).size()).is_equal(2)
