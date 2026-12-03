extends GdUnitTestSuite
## 탐침 (커밋 안 함 가지): 셋 싸움 120초 끊김 — 봇이 누구를 쫓고, 누가 얼마나 맞는지 5초마다.

const CASES := [["gyeongbokgung_1433", "yi_sun_sin", 90.0, 170.0], ["gyeongbokgung_1433", "shin_saimdang", 150.0, 240.0],
	["manchuria_395", "yi_sun_sin", 90.0, 170.0], ["gyeongbokgung_1433", "sejong", 280.0, 520.0]]


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


func test_trace() -> void:
	for c in CASES:
		await _one(c[0], c[1], c[2], c[3])


func _one(stage_id: String, hero: String, want: float, tap: float) -> void:
	var stage := load("res://data/stages/%s.tres" % stage_id) as StageTheme
	var group: Array = (stage.waves.waves[2] as WaveData).elite_group
	var grown: Array = await GrownHeroes.take(self, hero, 11, GrownHeroes.At.MID, stage_id)
	var h: HeroData = grown[0]
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, want, tap)
	sim.hero_override = h
	sim.start_hp_ratio = grown[2]
	sim.on_stage(stage_id, h)
	var scaled: Array = group.map(func(d: EnemyData) -> EnemyData: return BossHpScale.for_hero(ChaseSwitch.patch(ResourceLoader.load(d.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData), h))
	await sim.setup(scaled[0], 11)
	for i in range(1, scaled.size()):
		sim.group.append(sim.spawner.spawn_elite(Vector2(-220 + 440 * (i - 1), -300), scaled[i]))
	print("[trace] ==== %s %s grown level %d hp ratio %.2f" % [stage_id, hero, grown[1], grown[2]])
	for e in sim.group:
		var en := e as Enemy
		print("[trace] member %s hp %d speed %.0f" % [en.data.id, en.health.max, en.data.move_speed])
	var t := 0.0
	while t < 120.0:
		var r := sim.run(BossSim.Bot.DODGE, 5.0)
		t += 5.0
		var parts: Array = []
		for e in sim.group:
			if is_instance_valid(e):
				var en := e as Enemy
				parts.append("%s hp %d at %s d %.0f%s%s" % [en.data.id, en.health.current, str(en.global_position.round()),
					sim.player.global_position.distance_to(en.global_position), " *" if en == sim.boss else "",
					" stun" if en.is_stunned() else ""])
			else:
				parts.append("(gone)")
		print("[trace] t %.0f hero %s hp %d | %s | others %d" % [t, str(sim.player.global_position.round()),
			sim.player.health.current, " ; ".join(parts), sim.enemies().size()])
		if r["won"] or r["lost"]:
			print("[trace] end won %s lost %s at %.0f" % [r["won"], r["lost"], t])
			break
	sim.free_all()
