extends GdUnitTestSuite
## 2·3장 우두머리 여덟 어려움 '읽는 수' (BossReads 틀, build/plan/boss_difficulty_tools_12-04.md): 보통은 꺼짐,
## 어려움부터 내닫기 직후 노리기·버릇 읽기(주인 영웅 쪽 밀기/끌기 공격)·피했을 때만 이어 치기. 노량 가르기↔내려찍기는
## 보통 홑공격 → 어려움 '피했을 때만' → 지옥 늘 이음.

const BOSSES := ["myeongnyang_kurushima", "noryang_shimazu", "silla_relief_chief", "yodong_murongxi",
	"tsushima_pirate_chief", "four_garrisons_chief", "chochungdo2_mantis", "mukpodo_squirrel"]


func _d(id: String) -> EnemyData:
	return ResourceLoader.load("res://data/enemies/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _ids(list: Array[EnemyTraitData]) -> Array:
	return list.map(func(t: EnemyTraitData) -> StringName: return t.id)


func _all(e: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [e.patterns]
	for ph in e.phases:
		if ph:
			lists.append(ph.patterns)
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			var n := 0
			while x and n < 8:
				if not out.has(x):
					out.append(x)
				x = x.follow_up
				n += 1
	return out


func test_normal_has_no_reads() -> void:
	for id in BOSSES:
		var e := _d(id)
		for level in [0, 2, 5]:
			var ids := _ids(e.active_traits(level, 9, 0))
			assert_bool(ids.has(&"boss_dash_punish") or ids.has(&"boss_habit")).override_failure_message("%s 보통 %d" % [id, level]).is_false()
		if BossLevels.read_level(e, 0) > 0:  # 와키 틀 옮김 (12-14): read_level 1 = 보통에서도 피한 자리 이어치기
			continue
		for a in _all(BossLevels.apply(e, 0)):
			assert_bool(a.follow_if_evaded).override_failure_message(id).is_false()


func test_hard_and_hell_read_the_hero() -> void:
	for id in BOSSES:
		var e := _d(id)
		for mode in [1, 2]:
			var ts := e.active_traits(2, 1, mode)
			assert_array(_ids(ts)).override_failure_message("%s %d" % [id, mode]).contains([&"boss_dash_punish", &"boss_habit"])
			for t in ts:
				if t.kind == EnemyTraitData.Kind.HABIT:
					assert_bool(t.habit_far_attack != null or t.habit_near_attack != null).override_failure_message(id).is_true()
		var hard := BossLevels.apply(e, 1)
		var evaded := _all(hard).filter(func(a: EnemyAttackData) -> bool: return a.follow_if_evaded)
		if e.boss_feel.frame:  # 기술 4개 대장 (12-13): 어려움 더함은 뽑기뿐 — 피한 자리 이어치기(read level) 없음
			continue
		assert_int(evaded.size()).override_failure_message("%s: 어려움에 피했을 때만 이어 치기 없음" % id).is_greater(0)
		for a: EnemyAttackData in evaded:
			assert_float(a.follow_up.windup).is_greater_equal(0.8)  # 둘째 타도 읽히는 예고


func test_noryang_cut_slam_by_mode() -> void:
	var e := ResourceLoader.load("res://tests/data/shimazu_19_2e.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData  # 옛 시마즈 (4기술은 이음 없음)
	var pairs := func(b: EnemyData, only_evaded: bool) -> int:
		var n := 0
		for a in _all(b):
			var y := a.follow_up
			if y and ((a.kind == EnemyAttackData.Kind.CONE and y.kind == EnemyAttackData.Kind.SLAM)
					or (a.kind == EnemyAttackData.Kind.SLAM and y.kind == EnemyAttackData.Kind.CONE)) and a.follow_if_evaded == only_evaded:
				n += 1
		return n
	assert_int(pairs.call(BossLevels.apply(e, 0), false) + pairs.call(BossLevels.apply(e, 0), true)).is_equal(0)  # 보통 홑공격
	assert_int(pairs.call(BossLevels.apply(e, 1), true)).is_greater(0)  # 어려움: 피했을 때만
	assert_int(pairs.call(BossLevels.apply(e, 1), false)).is_equal(0)
	assert_int(pairs.call(BossLevels.apply(e, 2), false)).is_greater(0)  # 지옥: 늘 이음


## 지옥 수 (BossHell 공용 성질, 한산 보스 세션 틀): 속임수 하나(반 박자 늦춤 또는 방향 틀기 — 대마도는 방향 틀기)·호위 합·약점 노리기는 지옥만.
func test_hell_moves_only_on_hell() -> void:
	var turn := ["tsushima_pirate_chief"]  # 모용희는 33부터 늦춤 (칼 휘두르기는 예고가 영웅을 따라가 꺾어도 표가 안 난다)
	for id in BOSSES:
		var e := _d(id)
		var hard := _ids(e.active_traits(2, 1, 1))
		var hell := _ids(e.active_traits(2, 1, 2))
		var feint := &"boss_feint_turn" if turn.has(id) else &"boss_feint_late"
		for k in [feint, &"boss_escort_pin", &"boss_low_hp_press"]:
			assert_bool(hard.has(k)).override_failure_message("%s 어려움에 %s" % [id, k]).is_false()
			assert_bool(hell.has(k)).override_failure_message("%s 지옥에 %s 없음" % [id, k]).is_true()
		assert_int(hell.size()).is_less_equal(5)  # 읽는 수: 어려움 둘 + 지옥 셋 (+ 지옥 단계)
