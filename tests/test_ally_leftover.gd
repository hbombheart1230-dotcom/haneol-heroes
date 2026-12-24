extends GdUnitTestSuite
## 불려 온 영웅이 물러간 뒤 남은 풀벌레·도는 글자도 끝까지 친다 (몸이 바로 지워져 닿을 때마다 SCRIPT ERROR + 피해 0이던 것, 12-24).


func after_test() -> void:
	BossSim.reset_globals()


func test_leftover_hits_still_count_after_leaving() -> void:
	var heroes: Array = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"].map(func(x: String) -> HeroData: return load("res://data/heroes/%s.tres" % x))
	var sim := BossSim.new(self)
	sim.hero_override = heroes[2]
	await sim.setup(load("res://data/enemies/waegun_commander.tres") as EnemyData, 7, Vector2(0, -150))
	sim.boss.set_physics_process(false)
	var before := sim.boss.health.current
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin(heroes, heroes[2], &"chochungdo")).is_true()
	var ally := AllyHero.spawn_into(self, sim.player, rules, true)
	var body := ally.body
	var c := ally.caster.context()
	ally._leave()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(is_instance_valid(ally)).is_false()
	assert_bool(is_instance_valid(body)).is_true()
	assert_bool(body.visible).is_false()
	assert_bool(body.can_process()).is_false()
	assert_bool(c.tick_hit(sim.boss, 400)).is_true()
	assert_int(sim.boss.health.current).is_less(before)
	body.free()
	sim.free_all()
