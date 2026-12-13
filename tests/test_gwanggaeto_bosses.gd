extends GdUnitTestSuite
## 광개토 2장 요동 모용희 · 3장 신라 구원 왜 장수 (feel/gwanggaeto-bosses-v05, 설계 gwanggaeto_bosses_12-04.md).
## 공통 규칙은 BossRuleCheck (쏠 때 서 있지 않음·외쳐 부르는 원거리도 멀 때만 + 이어치기·제어 하나·보통 고정·묶음 금지 짝).

const YODONG := "res://data/enemies/yodong_murongxi.tres"
const SILLA := "res://data/enemies/silla_relief_chief.tres"
const ANY := "res://data/enemies/draw/silla_chief/arrow_rain.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _find(d: EnemyData, pred: Callable) -> EnemyAttackData:
	for a in BossRuleCheck.all_attacks(d):
		if pred.call(a):
			return a
	return null


func test_both_bosses_follow_the_common_rules() -> void:
	for path in [YODONG, SILLA]:
		var d := load(path) as EnemyData
		var probs := BossRuleCheck.problems(d)
		if d.boss_feel.frame:  # 기술 4개 (12-13 결정 7): 제어(쇠갈고리)는 어려움·지옥 뽑기로 — 보통엔 제어 없음
			probs = probs.filter(func(p: String) -> bool: return p != "control is a draw skill" and p != "pool 쇠갈고리 당기기 clashes")
		assert_array(probs).override_failure_message(path).is_empty()


func test_murongxi_hook_pulls_only_far_heroes_then_chops() -> void:
	var hook := _find(load(YODONG) as EnemyData, func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags)
	assert_int(hook.kind).is_equal(EnemyAttackData.Kind.PULL)
	assert_float(hook.min_range).is_greater_equal(320.0)
	assert_float(hook.pull_distance).is_greater(0.0)
	assert_object(hook.follow_up).is_not_null()


func test_murongxi_majesty_charge_leaves_a_big_opening() -> void:
	var d := load(YODONG) as EnemyData
	var m := _find(d, func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.CHARGE and a.windup >= 1.2)
	assert_object(m).is_not_null()
	assert_float(m.recovery).is_greater_equal(1.5)
	assert_float(m.miss_recovery).is_greater_equal(1.5)
	assert_bool(d.phases[1].patterns.has(m)).is_true()  # 3국면부터
	assert_bool(d.patterns.has(m) or d.phases[0].patterns.has(m)).is_false()


func test_murongxi_hell_is_the_snowstorm() -> void:
	var d := load(YODONG) as EnemyData
	assert_object(d.boss_feel.extra_phase.look).is_not_null()
	var lk := d.boss_feel.extra_phase.look
	assert_bool(lk.light_tint.b >= lk.light_tint.r).is_true()  # 차가운 빛 (붉지 않음)


func test_silla_shield_wall_stands_between_hero_and_boss_with_a_gap() -> void:
	var d := load(SILLA) as EnemyData
	var wall := _find(d, func(a: EnemyAttackData) -> bool: return "wall" in a.draw_tags and a.spawn_count == 2)
	assert_float(wall.spawn_gap).is_less(0.0)  # 보스 쪽으로
	var r := DrawRig.make(self, SILLA, ANY, 400.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, wall)
	var shields := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"silla_boss_shield")
	assert_int(shields.size()).is_equal(2)
	var to_boss := (e.global_position - p.global_position).normalized()
	var side := to_boss.orthogonal()
	var sides := []
	for s: Enemy in shields:
		var off := s.global_position - p.global_position
		assert_float(off.dot(to_boss)).is_greater(100.0)  # 영웅보다 보스 쪽
		sides.append(off.dot(side))
	assert_bool(sides[0] * sides[1] < 0.0).is_true()  # 가운데가 뚫림 (양옆에 하나씩)
	var gap := absf(sides[0] - sides[1]) - 2.0 * (shields[0] as Enemy).body_radius
	assert_float(gap).is_greater(wall.follow_up.width)  # 긴 창 줄이 빈틈을 지난다
	assert_int(wall.follow_up.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(wall.follow_up.length).is_greater_equal(400.0)


func test_boss_shield_reads_bigger_than_the_archer_captains() -> void:
	var big := load("res://data/enemies/silla_boss_shield.tres") as EnemyData
	var small := load("res://data/enemies/hansan_bamboo_shield.tres") as EnemyData  # 궁수 장 방패 틀 (작은 판)
	assert_float(big.body_radius).is_greater(small.body_radius)


func test_silla_third_phase_shoots_from_behind_shields() -> void:
	var d := load(SILLA) as EnemyData
	var w := _find(d, func(a: EnemyAttackData) -> bool: return "wall" in a.draw_tags and a.spawn_count == 3)
	assert_object(w).is_not_null()
	assert_int(w.follow_up.kind).is_equal(EnemyAttackData.Kind.SHOOT)
	assert_bool(d.phases[1].patterns.has(w)).is_true()


func test_pools_are_korean_and_swap_out_clashing_skills() -> void:
	var latin := RegEx.create_from_string("[A-Za-z]")
	for path in [YODONG, SILLA]:
		var d := load(path) as EnemyData
		var pool := d.boss_feel.draw_pool
		var four := d.boss_feel.frame != null  # 기술 4개 (12-13 결정 7): 뽑기 셋, 쇠갈고리 당기기(끌기)가 어려움·지옥 뽑기로
		assert_int(pool.skills.size()).is_equal(3 if four else 4)
		for s in pool.skills:
			assert_object(latin.search(s.draw_name)).is_null()
			if not four:
				assert_bool("pull" in s.draw_tags or "wall" in s.draw_tags or "root" in s.draw_tags).is_false()


func test_looks_are_their_own_files() -> void:
	assert_str((load(YODONG) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/murongxi/murongxi.tres")
	assert_str((load(SILLA) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/silla_great_chief/silla_great_chief.tres")  # 12-08 새 왜 대수장 시트 (feat/silla-chief b2bfb61d, 18.8)
