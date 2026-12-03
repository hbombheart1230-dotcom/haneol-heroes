extends GdUnitTestSuite
## 탐침 (합치지 않음): 사임당 한산 셋 120초 끊김 — 5초마다 누가 얼마나 맞는지, 봇이 누구를 겨누는지.

const CASES := [["hansan_1592", "shin_saimdang", 150.0, 240.0, 11], ["hansan_1592", "yi_sun_sin", 90.0, 170.0, 11]]


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


func test_trace() -> void:
	for c in CASES:
		await _one(c[0], c[1], c[2], c[3], c[4])


func _one(stage_id: String, hero: String, want: float, tap: float, s: int) -> void:
	var stage := load("res://data/stages/%s.tres" % stage_id) as StageTheme
	var group: Array = (stage.waves.waves[2] as WaveData).elite_group
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.MID, stage_id)
	var h: HeroData = grown[0]
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, want, tap)
	sim.hero_override = h
	sim.start_hp_ratio = grown[2]
	sim.on_stage(stage_id, h)
	var scaled: Array = group.map(func(d: EnemyData) -> EnemyData: return BossHpScale.for_hero(ChaseSwitch.patch(ResourceLoader.load(d.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData), h))
	await sim.setup(scaled[0], s)
	for i in range(1, scaled.size()):
		sim.group.append(sim.spawner.spawn_elite(Vector2(-220 + 440 * (i - 1), -300), scaled[i]))
	print("[trace] ==== %s %s grown level %d hp ratio %.2f" % [stage_id, hero, grown[1], grown[2]])
	var all: Array = [sim.boss] + sim.group
	var last := {}
	for e in all:
		var en := e as Enemy
		last[en] = en.health.current
		print("[trace] member %s hp %d speed %.0f" % [en.data.id, en.health.max, en.data.move_speed])
	var t := 0.0
	while t < 120.0:
		var r := sim.run(BossSim.Bot.DODGE, 5.0)
		t += 5.0
		var parts: Array = []
		for e in all:
			if is_instance_valid(e):
				var en := e as Enemy
				var took: int = int(last[en]) - en.health.current
				last[en] = en.health.current
				parts.append("%s hp %d (-%d) d %.0f%s%s%s%s" % [en.data.id, en.health.current, took,
					sim.player.global_position.distance_to(en.global_position), " AIM" if en == sim.aim else "",
					" stun" if en.is_stunned() else "", " frozen" if en.is_frozen() else "",
					" dead" if en.health.is_dead() else ""])
			else:
				parts.append("(gone)")
		print("[trace] t %.0f hero %s hp %d | %s | others %d" % [t, str(sim.player.global_position.round()),
			sim.player.health.current, " ; ".join(parts), sim.enemies().size()])
		if r["won"] or r["lost"]:
			print("[trace] end won %s lost %s at %.0f" % [r["won"], r["lost"], t])
			break
	sim.free_all()
