extends GdUnitTestSuite
## 우두머리 원거리 견제 (build/plan/boss_ranged_12-03.md, 메인 결정 2026-12-03 "추천 셋 그대로"):
## 한산 = 조총 부채 일제 사격 (보통 2단계부터 3발, 어려움 5발, 지옥 5발 두 번).

const HANSAN := preload("res://data/enemies/waegun_commander.tres")


func _volley(e: EnemyData, phase: int) -> EnemyAttackData:
	var list: Array = e.patterns if phase == 0 else (e.phases[phase - 1] as BossPhaseData).patterns
	for a: EnemyAttackData in list:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			return a
	return null


func test_hansan_volley_from_phase_two() -> void:
	assert_object(_volley(HANSAN, 0)).is_null()  # 1단계는 그대로 (배울 틈)
	for ph in HANSAN.phases.size():
		var v := _volley(HANSAN, ph + 1)
		assert_object(v).override_failure_message("단계 %d" % (ph + 1)).is_not_null()
		assert_int(v.shot_count).is_equal(3)
		assert_float(v.min_range).is_greater(0.0)  # 멀 때만 (붙으면 근접 기술)
		assert_float(v.trigger_range).is_greater(v.min_range)
		assert_int(v.damage).is_less(BigHitData.new().min_damage)  # 작은 공격 (큰 한 방 아님)
		assert_float(v.kite_while_aiming).is_greater(0.0)  # 쏘는 동안 서 있는 과녁이 되지 않게 (메인 12-03)
		assert_float(v.kite_after_shot).is_greater(0.0)


func test_hansan_volley_levels() -> void:
	var hard := BossLevels.apply(HANSAN, 1)
	var v1 := _volley(hard, 1)
	assert_int(v1.shot_count).is_equal(5)
	assert_object(v1.follow_up).is_null()
	var hell := BossLevels.apply(HANSAN, 2)
	var v2 := _volley(hell, 1)
	assert_int(v2.shot_count).is_equal(5)
	assert_object(v2.follow_up).is_not_null()  # 지옥: 한 번 더
	assert_int(v2.follow_up.shot_count).is_equal(5)
	assert_object(v2.follow_up.follow_up).is_null()
	assert_float(v2.follow_gap).is_greater_equal(BossLevels.MIN_FOLLOW_GAP)
	assert_bool(v2.chain_repeat).is_true()
	assert_int(_volley(HANSAN, 1).shot_count).is_equal(3)  # 원본 그대로
	assert_object(_volley(HANSAN, 1).follow_up).is_null()


## 경복궁 여진 추장: 붙으면(250px 안) 물러나며 활 — 보통 한 발, 어려움 두 발(다시 겨눔), 지옥 단계는 두 발 + 사슬 끌기.
func test_gyeong_kite_shot() -> void:
	var g: EnemyData = load("res://data/enemies/jurchen_chieftain.tres")
	assert_object(_volley(g, 0)).is_null()
	for ph in 2:  # 2·3단계
		var v := _volley(g, ph + 1)
		assert_object(v).is_not_null()
		assert_float(v.kite_while_aiming).is_greater(0.0)  # 겨누는 동안 물러남
		assert_float(v.kite_after_shot).is_greater(0.0)  # 쏜 뒤 경직에도 물러남 (한산 v5와 같은 박자 — 보통은 압박만)
		assert_float(v.trigger_range).is_less_equal(260.0)  # 붙었을 때만
		assert_object(v.follow_up).is_null()
	assert_object(_volley(BossLevels.apply(g, 1), 1).follow_up).is_not_null()  # 어려움: 한 번 더
	var hell: EnemyAttackData = null  # 지옥 단계 (15%, BossFeelData.extra_phase — 지옥에서만 붙음)
	for a: EnemyAttackData in g.boss_feel.extra_phase.patterns:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			hell = a
	assert_int(hell.follow_up.kind).is_equal(EnemyAttackData.Kind.SHOOT)
	assert_int(hell.follow_up.follow_up.kind).is_equal(EnemyAttackData.Kind.PULL)  # 물러난 끝에서 사슬 끌기
	assert_float(hell.kite_after_shot).is_greater(0.0)


## 초충도 개구리 장군: 침 뱉기 — 보통은 한 덩이(그대로), 어려움·지옥은 세 덩이(영웅 자리 + 둘레 둘), 떨어진 자리마다 끈끈이.
func test_chochung_spit_blobs() -> void:
	var f: EnemyData = load("res://data/enemies/cc_frog.tres")
	var spits := func(e: EnemyData) -> Array:
		var out: Array = []
		for l in [e.patterns] + e.phases.map(func(ph: BossPhaseData) -> Array: return ph.patterns):
			for a: EnemyAttackData in l:
				if a.kind == EnemyAttackData.Kind.SLAM and a.patch and a.radius > 0.0 and a.level_up and not a.level_up.marks_by_level.is_empty():
					out.append(a)
		return out
	var base: Array = spits.call(f)
	assert_int(base.size()).is_greater(0)
	for a: EnemyAttackData in base:
		assert_object(a.marks).is_null()  # 보통 한 덩이
	for a: EnemyAttackData in spits.call(BossLevels.apply(f, 1)):
		assert_int(a.marks.count).is_equal(2)  # 둘레 둘 + 영웅 자리 = 세 덩이
		assert_object(a.marks.patch).is_not_null()


## 표시 장판: 표시가 터지면 그 자리에 장판이 깔린다.
func test_mark_lays_patch() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var m := BossMark.new()
	m.data = BossMarkData.new()
	m.data.patch = load("res://data/enemies/patch/cc_slime.tres")
	sp.add_child(m)
	m.global_position = Vector2(120, 40)
	m._strike()
	var laid := 0
	for c in sp.get_children():
		if c is GroundPatch:
			laid += 1
			assert_vector((c as Node2D).global_position).is_equal(Vector2(120, 40))
	assert_int(laid).is_equal(1)


## 앞질러 겨누기 (스킬 세션 성질 LEAD_SHOT): 한산·경복궁 우두머리는 어려움부터 (min_level 2) 쏘기를 영웅 가는 쪽 앞에.
func test_lead_from_hard() -> void:
	for p in ["res://data/enemies/waegun_commander.tres", "res://data/enemies/jurchen_chieftain.tres"]:
		var lead: EnemyTraitData = null
		for t: EnemyTraitData in (load(p) as EnemyData).traits:
			if t.kind == EnemyTraitData.Kind.LEAD_SHOT:
				lead = t
		assert_object(lead).override_failure_message(p).is_not_null()
		assert_int(lead.min_level).is_equal(2)  # 어려움부터 (보통은 그대로)
		assert_int(lead.normal_from_wave).is_equal(0)
