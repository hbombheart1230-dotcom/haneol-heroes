extends GdUnitTestSuite
## 탐침 (커밋 안 함): 초충도 3물결 정예 무리(사마귀·뜀 대장·북 딱정벌레)를 사임당이 칠 때 긴 내닫기 1.7배 vs 1.0배.
## 긴 내닫기마다 가장 가까운 적과의 각(0 = 그쪽으로)과 끝 거리를 찍는다.

const HERO := "shin_saimdang"


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	WalkChargeData.get_default().dash_mult = 1.7
	BossSim.reset_globals()


func test_probe() -> void:
	var stage := load("res://data/stages/chochungdo.tres") as StageTheme
	var group: Array = (stage.waves.waves[2] as WaveData).elite_group
	for mult in [1.7, 1.0]:
		for s in [11, 23]:
			WalkChargeData.get_default().dash_mult = mult
			var grown: Array = await GrownHeroes.take(self, HERO, s, GrownHeroes.At.MID, "chochungdo")
			var h: HeroData = grown[0]
			var sim := BossSim.new(self)
			sim.use_hero("res://data/heroes/%s.tres" % HERO, 150.0, 240.0)
			sim.hero_override = h
			var scaled: Array = group.map(func(d: EnemyData) -> EnemyData: return BossHpScale.for_hero(ChaseSwitch.patch(ResourceLoader.load(d.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData), h))
			await sim.setup(scaled[0], s)
			for i in range(1, scaled.size()):
				sim.group.append(sim.spawner.spawn_elite(Vector2(-220 + 440 * (i - 1), -300), scaled[i]))
			var st := {"n": 0, "toward": 0, "away": 0, "side": 0, "ends": [], "plain": 0}
			var walk: WalkCharge = sim.caster.dash_auto.walk
			var p := sim.player
			walk.long_started.connect(func(at: Vector2, d: Vector2) -> void:
				st["n"] += 1
				var best := INF
				var off := Vector2.ZERO
				for e in sim.enemies():
					var en := e as Enemy
					if en and en.global_position.distance_to(at) < best:
						best = en.global_position.distance_to(at)
						off = en.global_position - at
				var ang := absf(rad_to_deg(d.angle_to(off)))
				st["toward" if ang < 45.0 else ("away" if ang > 135.0 else "side")] += 1)
			walk.long_ended.connect(func(f: Vector2, t: Vector2) -> void: st["ends"].append(roundi(f.distance_to(t))))
			p.dash_started.connect(func(_d: Vector2) -> void:
				if not walk.long_dash:
					st["plain"] += 1)
			var r := sim.run(BossSim.Bot.DODGE, 240.0)
			var ends: Array = st["ends"]
			var avg := 0.0
			for e in ends:
				avg += e
			print("[ldash-probe] mult %.1f seed %d: %s in %.1fs, dist %.0f, long %d (toward %d side %d away %d), plain %d, long len avg %.0f" % [mult, s, "WIN" if r["won"] else "LOSE", r["time"], r["dist"], st["n"], st["toward"], st["side"], st["away"], st["plain"], avg / maxf(ends.size(), 1)])
			sim.free_all()
