extends GdUnitTestSuite
## 패가 갈래 규칙을 키움 (사용자 12-14 '추천'): 켜진 규칙 + 그 갈래 패를 가졌을 때만 규칙 값이 바뀐다 (RuleTwist, BranchRule.v).
## 물결 = 거리·연쇄·비틀거림·동시 수, 칼 = 칼자국 2개·옮겨붙음·큰 터짐·대장 깎기·유지 시간. 패 화면 한 줄.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const TIDE := preload("res://data/upgrades/branch_rules/yi_sun_sin_tide.tres")
const CUT := preload("res://data/upgrades/branch_rules/yi_sun_sin_cut.tres")

var rules: UpgradeFormsData
var keep := {}
var player: Player
var now := 100.0


func before_test() -> void:
	rules = UpgradeFormsData.get_default()
	keep = {"rules_on": rules.rules_on, "lock_on": rules.lock_on, "lock_at": rules.lock_at, "rule_at": rules.rule_at}
	rules.rules_on = true
	rules.lock_on = true
	rules.lock_at = 3
	rules.rule_at = 3
	SynergyState.reset()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)


func after_test() -> void:
	for k in keep:
		rules.set(k, keep[k])
	SynergyState.reset()
	EnemyAttack.clock = Callable()
	for c in get_children():
		if c is EnemyFling or c is BranchCutLayer:
			remove_child(c)
			c.free()


func _enemy(pos := Vector2(120, 0)) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 99999
	e.health.current = 99999
	return e


func _ctx(skill_id: StringName) -> SkillContext:
	var c := SkillContext.new()
	c.player = player
	c.hit_stop_enabled = false
	c.skill = SkillDef.new()
	c.skill.id = skill_id
	return c


func _wave(extra: Dictionary = {}) -> Dictionary:
	var s := {&"pado_more": 1, &"pado_long": 1, &"haeil_big": 1}
	s.merge(extra, true)
	return s


func _blade(extra: Dictionary = {}) -> Dictionary:
	var s := {&"haeryong_deep": 1, &"haeryong_wide": 1, &"counter_window": 1}
	s.merge(extra, true)
	return s


func test_every_normal_card_of_both_branches_has_a_twist_line() -> void:
	for br in YI.upgrade_pool.branches:
		var rule := br.rule.effect as BranchRule
		for u in YI.upgrade_pool.upgrades:
			if u.branch == br.id and u != br.reward:
				assert_object(rule.twist_of(u.id)).override_failure_message("%s has no twist" % u.id).is_not_null()
				assert_str(rule.twist_of(u.id).line).is_not_empty()
				assert_bool(rule.get(rule.twist_of(u.id).mod.property) != null).override_failure_message("%s: no rule value" % u.id).is_true()


func test_values_change_only_while_rule_on_and_card_held() -> void:
	var tide := TIDE.effect as BranchRuleTide
	BranchRules.refresh(YI.upgrade_pool, {&"pado_long": 1, &"haeryong_wide": 1})  # 아직 안 잠김
	assert_float(float(tide.v(&"dist_mult"))).is_equal(tide.dist_mult)
	BranchRules.refresh(YI.upgrade_pool, _wave())
	assert_float(float(tide.v(&"dist_mult"))).is_equal_approx(tide.dist_mult * 1.25, 0.001)
	assert_int(int(tide.v(&"max_live"))).is_equal(tide.max_live + 2)
	assert_float(float(tide.v(&"chain_mult"))).is_equal_approx(0.5, 0.001)
	assert_float(float(tide.v(&"bump_stun"))).is_equal(0.0)  # 빠른 충전 안 가짐
	rules.rules_on = false
	BranchRules.refresh(YI.upgrade_pool, _wave())
	assert_float(float(tide.v(&"dist_mult"))).is_equal(tide.dist_mult)


func test_bump_staggers_and_chains_once() -> void:
	var tide := TIDE.effect as BranchRuleTide
	BranchRules.refresh(YI.upgrade_pool, _wave({&"haeil_fast": 1}))
	var o := _enemy()
	tide._bump(o, Vector2.RIGHT, 20, player, false)
	assert_bool(o.is_stunned()).is_true()
	assert_bool(o.launch.active()).is_true()  # 연파: 짧게 한 번 밀림
	var o2 := _enemy(Vector2(200, 0))
	tide._bump(o2, Vector2.RIGHT, 20, player, true)  # 연쇄로 밀린 적이 부딪힌 것은 다시 안 번짐
	assert_bool(o2.launch.active()).is_false()
	assert_bool(o2.is_stunned()).is_true()


func test_slide_arms_bump_on_the_fling() -> void:
	var tide := TIDE.effect as BranchRuleTide
	BranchRules.refresh(YI.upgrade_pool, _wave())
	assert_bool(tide.push(_ctx(&"pado"), _enemy(), 20)).is_true()
	assert_bool(EnemyFling.last.on_bump.is_valid()).is_true()


func test_deep_wave_gives_two_scars() -> void:
	var cut := CUT.effect as BranchRuleCut
	BranchRules.refresh(YI.upgrade_pool, _blade())
	var en := _enemy()
	cut.adjust(_ctx(&"haeryong"), en, 10)
	assert_int(cut.count(en)).is_equal(2)
	now += 1.0
	cut.adjust(_ctx(&"counter"), en, 10)  # 울돌목은 하나
	assert_int(cut.count(en)).is_equal(3)


func test_burst_spreads_scars_to_nearest() -> void:
	var cut := CUT.effect as BranchRuleCut
	BranchRules.refresh(YI.upgrade_pool, _blade())
	var en := _enemy()
	var near := _enemy(Vector2(180, 0))
	var far := _enemy(Vector2(600, 0))
	var extra := 0
	for i in cut.need_of(en):
		extra = cut.add(null, en, 10)
		now += cut.hit_gap + 0.01
	assert_int(extra).is_greater(0)
	assert_int(cut.count(near)).is_equal(2)
	assert_int(cut.count(far)).is_equal(0)
	cut.add(null, near, 10)  # 옮겨붙은 직후 같은 순간의 직접 명중도 쌓인다 (옮겨붙음이 간격을 막지 않음)
	assert_int(cut.count(near)).is_equal(3)


func test_spread_that_fills_a_row_deals_its_burst() -> void:
	var cut := CUT.effect as BranchRuleCut
	BranchRules.refresh(YI.upgrade_pool, _blade())
	var en := _enemy()
	var near := _enemy(Vector2(180, 0))
	for i in cut.need_of(near) - 2:
		cut.add(null, near, 10)
		now += cut.hit_gap + 0.01
	var before := near.health.current
	for i in cut.need_of(en):
		cut.add(null, en, 10)
		now += cut.hit_gap + 0.01
	assert_int(cut.count(near)).is_equal(0)  # 옮겨붙은 2개로 다 차서 터짐
	assert_int(near.health.current).is_less(before)


func test_keep_time_and_big_burst() -> void:
	var cut := CUT.effect as BranchRuleCut
	BranchRules.refresh(YI.upgrade_pool, _blade({&"haeryong_finish": 1}))
	assert_float(float(cut.v(&"keep_time"))).is_equal_approx(cut.keep_time + 2.0, 0.001)
	assert_float(cut.frac_of(_enemy())).is_equal_approx(cut.burst_frac + 0.15, 0.001)
	assert_float(float(cut.v(&"burst_size"))).is_equal_approx(1.25, 0.001)
	var en := _enemy(Vector2(400, 0))
	cut.add(null, en, 10)
	now += cut.keep_time + 1.0  # 기본 유지 시간은 지났지만 +2초 안
	assert_int(cut.count(en)).is_equal(1)


func test_counter_power_turns_on_boss_chip() -> void:
	var cut := CUT.effect as BranchRuleCut
	BranchRules.refresh(YI.upgrade_pool, _blade())
	assert_float(float(cut.v(&"break_per_mark"))).is_equal(0.0)
	BranchRules.refresh(YI.upgrade_pool, _blade({&"counter_power": 1}))
	assert_float(float(cut.v(&"break_per_mark"))).is_greater(0.0)


func test_card_line_before_and_after_lock() -> void:
	var pool := YI.upgrade_pool
	var u := pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.id == &"pado_long")[0] as UpgradeDef
	BranchRules.refresh(pool, {&"pado_long": 1})
	assert_str(UpgradeCardHints.rule_line(u, pool)).is_equal("잠기면 물살 · 미끄럼 거리 +25%")
	BranchRules.refresh(pool, _wave())
	assert_str(UpgradeCardHints.rule_line(u, pool)).is_equal("물살 · 미끄럼 거리 +25%")
	rules.rules_on = false
	assert_str(UpgradeCardHints.rule_line(u, pool)).is_empty()


## 12-20 사용자 '회색 X … 때리면 적 몸통에 크게': 터짐은 엇갈린 은빛 두 획이 아니라 영웅색 붓 칼획 하나 (사임당식:
## burst_draw초에 머리가 칠함 곡선으로 끝까지, 그 뒤 꼬리부터 마름). 색은 회색·은빛이 아님 (채도 있음).
func test_burst_is_one_hero_coloured_stroke_drawn_on() -> void:
	var lk := ((CUT as SynergyDef).effect as BranchRuleCut).look
	assert_float(lk.burst_draw).is_equal_approx(0.24, 0.001)
	assert_float(lk.burst_color.s).is_greater(0.3)
	assert_float(lk.burst_light.s).is_greater(0.3)  # 빛 심도 은빛 아님
	var s0 := BranchCutLayer.span(0.0, lk)
	var s1 := BranchCutLayer.span(lk.burst_draw, lk)
	var s2 := BranchCutLayer.span(lk.burst_total(), lk)
	assert_float(s0.y).is_equal_approx(0.0, 0.001)
	assert_vector(s1).is_equal_approx(Vector2(0, 1), Vector2(0.001, 0.001))
	assert_float(BranchCutLayer.span(lk.burst_draw * 0.5, lk).y).is_equal_approx(0.75, 0.001)  # 1-(1-k)²
	assert_vector(s2).is_equal_approx(Vector2(1, 1), Vector2(0.001, 0.001))
	assert_bool("second_delay" in lk).is_false()
