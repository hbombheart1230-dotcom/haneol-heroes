extends GdUnitTestSuite
## 지옥 단계 (D1): 난이도 2 이상이면 BossFeelData.extra_phase를 단계 끝에 하나 더 붙인다 (이어치기 사슬, 수치 올리기 아님).
## 보통·어려움은 단계 수 그대로, 원본 데이터는 바뀌지 않는다.

const BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres", "res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]


func after_test() -> void:
	BossSim.reset_globals()


func _chain_len(a: EnemyAttackData) -> int:
	var n := 0
	while a:
		n += 1
		a = a.follow_up
	return n


func test_hell_adds_one_more_phase_only_from_level_two() -> void:
	for path: String in BOSSES:
		var boss := load(path) as EnemyData
		var n := boss.phases.size()
		assert_object(boss.boss_feel.extra_phase).is_not_null()
		assert_int(BossDraw.apply(boss, 4, -1, 0).phases.size()).is_equal(n)
		assert_int(BossDraw.apply(boss, 4, -1, 1).phases.size()).is_equal(n)
		var hell := BossDraw.apply(boss, 4, -1, 2)
		assert_int(hell.phases.size()).is_equal(n + 1)
		assert_int(boss.phases.size()).is_equal(n)  # 원본 그대로
		var last: BossPhaseData = hell.phases[n]
		assert_float(last.hp_frac).is_less(boss.phases[n - 1].hp_frac)
		assert_int(BossPhases.due(hell.phases, n, last.hp_frac - 0.01)).is_equal(n + 1)


func test_hell_phase_opens_with_a_three_link_chain_and_keeps_the_draws() -> void:
	for path: String in BOSSES:
		var boss := load(path) as EnemyData
		var hell := BossDraw.apply(boss, 9, -1, 2)
		var last: BossPhaseData = hell.phases[hell.phases.size() - 1]
		var longest := 0
		for a: EnemyAttackData in last.patterns:
			longest = maxi(longest, _chain_len(a))
		var four := boss.boss_feel.frame != null and boss.id != &"waegun_commander"  # 갈로한 기술 4개 (12-13): 지옥 단계도 같은 넷 — 가장 긴 사슬은 말 돌진 두 번
		assert_int(longest).is_greater_equal(2 if four else 3)
		var names := BossDraw.picks_of(hell).map(func(a: EnemyAttackData) -> String: return a.draw_name)
		for a: EnemyAttackData in last.patterns.filter(func(x: EnemyAttackData) -> bool: return x.draw_name != ""):
			assert_bool(a.draw_name in names).is_true()
		var want := BossDraw.picks_of(hell).size()  # 뽑은 것 모두 (똑똑함 2 = 셋, 금지 짝이면 덜 찰 수 있음)
		assert_int(want).is_less_equal(BossDraw.draws_for(boss.boss_feel.draw_pool, 2) if boss.boss_feel.draw_pool else 0)
		assert_int(last.patterns.filter(func(x: EnemyAttackData) -> bool: return x.draw_name != "").size()).is_equal(want)


func test_hell_chain_links_change_kind_each_step() -> void:
	for path: String in BOSSES:
		var boss := load(path) as EnemyData
		var a: EnemyAttackData = boss.boss_feel.extra_phase.patterns[0]
		if boss.boss_feel.frame:  # 와키자카 기술 4개 (12-13): 지옥 단계도 같은 넷 + 뽑기 둘, 첫 수는 3연 베기 (되풀이 사슬, 같은 꼴)
			if boss.id == &"waegun_commander":
				assert_bool(a.chain_repeat).is_true()
			continue  # 갈로한·오이당 기술 4개도 지옥 단계는 같은 넷 (갈로한 사슬은 말 돌진 두 번뿐, 오이당 첫 수는 후려치기 → 내려찍기 → 혀)
		var n := 0
		while a and a.follow_up:
			assert_int(a.follow_up.kind).is_not_equal(a.kind)  # 같은 꼴을 잇지 않는다 (베기 → 돌진 → 충격파·돌기)
			a = a.follow_up
			n += 1
		assert_int(n).is_greater_equal(2)


func test_empty_extra_phase_inherits_the_last_phase_attacks_and_draws() -> void:
	var boss := (load(BOSSES[0]) as EnemyData).duplicate() as EnemyData
	var feel := boss.boss_feel.duplicate() as BossFeelData
	var empty := BossPhaseData.new()
	empty.hp_frac = 0.1
	feel.extra_phase = empty
	feel.smarts_follow = null  # 이어치기 한 고리 더(똑똑함 2부터)는 사슬을 복사해 'in'이 안 맞는다 — 이 시험은 단계 물려받기만 본다
	boss.boss_feel = feel
	var hell := BossDraw.apply(boss, 2, -1, 2)
	var prev: BossPhaseData = boss.phases[boss.phases.size() - 1]
	var last: BossPhaseData = hell.phases[hell.phases.size() - 1]
	assert_int(last.patterns.size()).is_equal(prev.patterns.size() + BossDraw.picks_of(hell).size())  # 앞 단계 공격 + 뽑은 것 (똑똑함 2 = 셋)
	for a in prev.patterns:
		assert_bool(a in last.patterns).is_true()
	assert_int(empty.patterns.size()).is_equal(0)  # 원본 단계는 그대로


func test_hell_phase_multipliers_match_the_last_normal_phase() -> void:
	for path: String in BOSSES:
		var boss := load(path) as EnemyData
		var prev: BossPhaseData = boss.phases[boss.phases.size() - 1]
		var ph := boss.boss_feel.extra_phase
		assert_float(ph.cooldown_mult).is_equal(prev.cooldown_mult)  # 수치 올리기 없음
		assert_float(ph.stagger_gauge_mult).is_equal(prev.stagger_gauge_mult)
		assert_float(ph.stagger_immune).is_equal(prev.stagger_immune)
		assert_float(ph.invuln_time).is_equal(prev.invuln_time)
