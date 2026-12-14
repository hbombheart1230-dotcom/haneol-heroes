extends GdUnitTestSuite
## 순신 형 고르기 + 갈래 잠금 (사용자 12-13 '추천' 1+2): FormPick·BranchLock·새 형 동작·패 화면 줄.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var rules: UpgradeFormsData
var keep := {}
var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	rules = UpgradeFormsData.get_default()
	keep = {"forms_on": rules.forms_on, "lock_on": rules.lock_on, "lock_at": rules.lock_at, "lock_weight": rules.lock_weight,
		"lock_lifts_cap": rules.lock_lifts_cap}
	rules.forms_on = true
	rules.lock_on = true
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	for k in keep:
		rules.set(k, keep[k])
	for c in get_children():
		if c is YiWaterPath or c is Projectile or c is DamageZone:
			remove_child(c)
			c.free()


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r


func test_every_skill_has_two_forms_with_distinct_targets() -> void:
	var pool := HERO.major_pool
	for slot in [&"tap", &"dash", &"charge", &"counter"]:
		var forms := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.form_of == slot)
		assert_int(forms.size()).is_equal(2)
		for u: UpgradeDef in forms:
			assert_int(u.max_stacks).is_equal(1)
			for m in u.mods:
				assert_str(String(m.target)).is_equal(String(slot))
				assert_bool(m.property in HERO.kit.get(slot)).is_true()


func test_roll_offers_both_forms_of_one_open_skill_then_closes_the_other() -> void:
	var pool := HERO.major_pool
	var offer := FormPick.roll(pool, _rng(), {}, 3)
	assert_int(offer.size()).is_equal(2)
	assert_str(String(offer[0].form_of)).is_equal(String(offer[1].form_of))
	var stacks := {offer[0].id: 1}
	assert_bool(FormPick.closed(pool, offer[1], stacks)).is_true()
	assert_bool(FormPick.closed(pool, offer[0], stacks)).is_false()
	for i in 20:  # 고른 칸은 다시 안 뜬다
		for u in FormPick.roll(pool, _rng(), stacks, 3):
			assert_str(String(u.form_of)).is_not_equal(String(offer[0].form_of))
	var all := {}
	for u in pool.upgrades:
		if FormPick.taken(pool, u.form_of, all) == null:
			all[u.id] = 1
	assert_int(all.size()).is_equal(4)
	assert_int(FormPick.roll(pool, _rng(), all, 3).size()).is_equal(0)  # 네 칸 다 고름 → 큰 변형 끝


func test_forms_off_is_the_old_roll() -> void:
	rules.forms_on = false
	var offer := FormPick.roll(HERO.major_pool, _rng(), {}, 3)
	assert_int(offer.size()).is_equal(3)
	assert_bool(FormPick.closed(HERO.major_pool, HERO.major_pool.upgrades[4], {HERO.major_pool.upgrades[0].id: 1})).is_false()


func test_heroes_without_forms_keep_the_old_roll() -> void:
	var gw := load("res://data/heroes/gwanggaeto.tres") as HeroData
	assert_int(FormPick.roll(gw.major_pool, _rng(), {}, 3).size()).is_equal(3)


func test_branch_lock_needs_lock_at_and_a_lead() -> void:
	var pool := HERO.upgrade_pool
	assert_str(String(BranchLock.locked(pool, {&"pado_more": 2}))).is_equal("")
	assert_str(String(BranchLock.locked(pool, {&"pado_more": 2, &"haeil_big": 1}))).is_equal("wave")
	assert_str(String(BranchLock.locked(pool, {&"pado_more": 3, &"haeryong_wide": 3}))).is_equal("")  # 같으면 안 잠김
	rules.lock_on = false
	assert_str(String(BranchLock.locked(pool, {&"pado_more": 3}))).is_equal("")


func test_locked_branch_weights_up_and_shuts_the_other_reward() -> void:
	var pool := HERO.upgrade_pool
	var stacks := {&"pado_more": 3, &"pado_long": 2, &"haeil_big": 1, &"haeryong_wide": 3, &"haeryong_deep": 2}
	var wave_card: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"haeil_fast")[0]
	var blade_card: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"counter_window")[0]
	assert_str(String(BranchLock.locked(pool, stacks))).is_equal("wave")
	assert_float(pool.weight_of(wave_card, stacks)).is_equal_approx(wave_card.weight * rules.lock_weight, 0.001)
	assert_float(pool.weight_of(blade_card, stacks)).is_equal_approx(blade_card.weight, 0.001)
	# 칼도 6장이지만 물결로 잠겨 칼 변형은 닫히고 물결 변형만
	var due := BranchReward.due(pool, stacks)
	assert_object(due).is_not_null()
	assert_str(String(due.branch)).is_equal("wave")
	assert_bool(BranchLock.shut(pool, &"blade", stacks)).is_true()


func test_branch_reward_comes_at_six() -> void:
	var pool := HERO.upgrade_pool
	assert_object(BranchReward.due(pool, {&"pado_more": 3, &"pado_long": 2})).is_null()
	assert_object(BranchReward.due(pool, {&"pado_more": 3, &"pado_long": 2, &"haeil_big": 1})).is_not_null()


func test_lock_lifts_the_per_skill_card_cap() -> void:
	var p := Player.new()
	p.hero = HERO
	add_child(auto_free(p))
	var b := RunBuild.new()
	b.begin(p, null, null, false)
	SkillGrowthData.mode = 0
	var wide: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"haeryong_wide")[0]
	for i in 3:
		b.apply(wide)
	assert_bool(b.card_capped(wide, 1)).is_false()  # 칼 3장, 물결 0 → 칼로 잠김 → 4장째 열림
	rules.lock_on = false
	assert_bool(b.card_capped(wide, 1)).is_true()  # 잠금 끔: 보통 기술당 3장
	SkillGrowthData.mode = -1


func test_trail_form_leaves_a_path_that_later_dashes_strike() -> void:
	var s: PadoSkill = HERO.kit.dash.duplicate()
	player.facing = Vector2.RIGHT
	s.cast(ctx, 0.0)
	assert_int(get_children().filter(func(c: Node) -> bool: return c is YiWaterPath).size()).is_equal(0)
	s.leave_path_time = 4.0
	s.cast(ctx, 0.0)
	assert_int(get_children().filter(func(c: Node) -> bool: return c is YiWaterPath).size()).is_equal(1)
	var e := _enemy_at(Vector2(200, 0))  # 남은 물길 위
	player.facing = Vector2.DOWN  # 다음 파도격은 다른 쪽으로
	var hp0: int = e.health.current
	s.cast(ctx, 0.0)
	assert_int(e.health.current).is_less(hp0)


func test_storm_sign_fires_counter_blades_from_haeryong() -> void:
	var p := Player.new()
	p.hero = HERO
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	ctx.player = p
	var s: HaeryongSkill = HERO.kit.tap.duplicate()
	assert_int(s.storm_blades(ctx)).is_equal(0)
	s.finish_blades = 8
	assert_int(s.storm_blades(ctx)).is_equal(8)
	assert_int(s.storm_blades(ctx)).is_equal(0)  # 같은 마무리를 메아리가 다시 써도 한 번만


func test_card_lines_show_closed_and_locked() -> void:
	var p := Player.new()
	p.hero = HERO
	add_child(auto_free(p))
	var b := RunBuild.new()
	b.begin(p, null, null, false)
	var whirl: UpgradeDef = b.hero.major_pool.upgrades[0]
	var show := BranchShowData.get_default()
	var show0 := show.on
	show.on = false  # 예전 화면 (시험 스위치 '지금'): 닫힘 줄은 미리 보기 줄 안 — 새 화면은 패 아래 큰 글 (test_branch_show)
	var lines := UpgradeCardHints.lines(whirl, b, {}, 1, true)
	show.on = show0
	assert_str(" ".join(lines)).contains("이어 베기 닫힘")
	assert_str(UpgradeCardHints.form_line(whirl, b.hero.major_pool)).contains("이어 베기 닫힘")
	var blade_card: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"counter_window")[0]
	var stacks := {&"pado_more": 3, &"pado_long": 1}
	assert_str(UpgradeCardHints.branch_line(blade_card, b.hero.upgrade_pool, stacks, 1)).contains("닫힘")
	rules.forms_on = false
	assert_int(UpgradeCardHints.lines(whirl, b, {}, 1, true).size()).is_equal(UpgradeCardHints.major_numbers(whirl).size())


func test_sim_env_switches_rules_for_pairs() -> void:
	var d := UpgradeFormsData.new()
	UpgradeFormsData.sim_env(d, "")
	assert_bool(d.forms_on and d.lock_on).is_true()
	UpgradeFormsData.sim_env(d, "off")
	assert_bool(d.forms_on or d.lock_on).is_false()
	UpgradeFormsData.sim_env(d, "forms")
	assert_bool(d.forms_on and not d.lock_on).is_true()
	UpgradeFormsData.sim_env(d, "lock")
	assert_bool(d.lock_on and not d.forms_on).is_true()


func test_form_order_is_rolled_so_first_card_bots_see_both() -> void:
	var firsts := {}
	var rng := RandomNumberGenerator.new()
	for s in 40:
		rng.seed = s
		firsts[FormPick.roll(HERO.major_pool, rng, {}, 3)[0].id] = true
	assert_int(firsts.size()).is_equal(8)  # 네 칸 × 형 둘 모두 맨 앞에 나온 적이 있다
