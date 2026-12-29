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
	assert_object(body.get_node_or_null("PlayerView")).is_null()  # 안 보이는 3D 화면을 그리지 않는다
	assert_bool(c.tick_hit(sim.boss, 400)).is_true()
	assert_int(sim.boss.health.current).is_less(before)
	body.free()
	sim.free_all()


## 감춘 몸은 적의 겨눔 대상이 아니고, ally_linger초 뒤나 판이 지워질 때 함께 없어진다 (구역을 옮겨도 그 자리에 감춰진 채 시간이 되면 끝).
func test_hidden_body_is_no_target_and_goes_away() -> void:
	for by_scene: bool in [true, false]:
		var world := Node2D.new()
		add_child(world)
		var heroes: Array = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"].map(func(x: String) -> HeroData: return load("res://data/heroes/%s.tres" % x))
		var sim := BossSim.new(self)
		sim.hero_override = heroes[2]
		await sim.setup(load("res://data/enemies/waegun_commander.tres") as EnemyData, 7, Vector2(0, -150))
		var d := HomeSummonData.get_default().duplicate() as HomeSummonData
		d.ally_linger = 0.2
		var rules := HomeSummonRules.new(d)
		assert_bool(rules.begin(heroes, heroes[2], &"chochungdo")).is_true()
		var ally := AllyHero.spawn_into(world, sim.player, rules, true)
		var body := ally.body
		ally._leave()
		await get_tree().physics_frame
		await get_tree().physics_frame
		assert_bool(is_instance_valid(body)).is_true()
		assert_object(sim.spawner.target).is_same(sim.player)  # 적은 고른 영웅만 겨눈다
		assert_object(sim.boss.target).is_same(sim.player)
		assert_int(get_tree().get_nodes_in_group(AllyHero.GROUP).size()).is_equal(0)  # '동료가 판에 있음'에 안 셈
		assert_array(body.get_groups()).is_empty()
		if by_scene:
			world.free()  # 판이 먼저 끝남: 몸도 같이, 남은 시계는 조용히 지나간다
			assert_bool(is_instance_valid(body)).is_false()
			for i in ceili(0.4 * Engine.physics_ticks_per_second):  # 남은 시계는 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
				await get_tree().physics_frame
		else:
			for i in ceili(0.4 * Engine.physics_ticks_per_second):  # 남은 시계는 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
				await get_tree().physics_frame
			assert_bool(is_instance_valid(body)).is_false()
			world.free()
		sim.free_all()
