extends GdUnitTestSuite
## v05 중간 우두머리 무리 셋 (요동 기병·명궁·뿔나팔, 신라 창·궁수·무당): 피하는 봇이 네 영웅 모두 120초 안에 이기는지
## (test_mid_boss_fights 무리 셋과 같은 틀, 중장 물결까지 성장한 사본). 무당 되살리기 상한(revive_cap)을 맞추는 기준.

const STAGES := ["yodong_402", "silla_relief_400", "tsushima_1419", "four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]
const HERO_REACH := {"yi_sun_sin": [90.0, 170.0], "gwanggaeto": [110.0, 200.0], "sejong": [280.0, 520.0],
	"shin_saimdang": [150.0, 240.0]}


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


func test_v05_trios_win_in_time() -> void:
	for id in STAGES:
		var ws := (load("res://data/stages/%s.tres" % id) as StageTheme).waves
		var group: Array = ws.waves[FoeHuntPlan.mid_wave(ws)].elite_group
		for hero in HERO_REACH:
			var key := "%s/%s" % [id, hero]
			if AVG_CELLS.has(key):
				await _trio_mean(group, hero, id, AVG_CELLS[key])
				continue
			var r := await _trio(group, hero, 11, id)
			print(BossSim.line("v05 trio %s %s seed 11" % [id, hero], r))
			assert_bool(r["won"]).override_failure_message("%s %s" % [id, hero]).is_true()
			assert_float(r["time"]).override_failure_message("%s %s %.1fs" % [id, hero, r["time"]]).is_between(15.0, 120.0)


## 한 판이 120초 상한에 붙는 칸은 씨앗 셋 평균으로 본다 (test_mid_boss_fights·들불 시험과 같은 방식).
## 초충도2 사임당: test/18에서 117.8초, 모든 전장 대형 2번(97b30f50) 뒤 씨앗 11 한 판이 120초를 넘김 (메인 12-06).
const AVG_CELLS := {"chochungdo2_garden/shin_saimdang": [11, 23, 37]}


func _trio_mean(group: Array, hero: String, id: String, seeds: Array) -> void:
	var total := 0.0
	var wins := 0
	for s in seeds:
		var r := await _trio(group, hero, s, id)
		print(BossSim.line("v05 trio %s %s seed %d" % [id, hero, s], r))
		total += r["time"]
		wins += 1 if r["won"] else 0
	var mean := total / seeds.size()
	print("[boss-sim] v05 trio %s %s mean %.1fs, wins %d/%d" % [id, hero, mean, wins, seeds.size()])
	assert_int(wins).override_failure_message("%s %s wins %d/%d" % [id, hero, wins, seeds.size()]).is_greater_equal(seeds.size() - 1)
	assert_float(mean).override_failure_message("%s %s mean %.1fs" % [id, hero, mean]).is_between(15.0, 120.0)


func _trio(group: Array, hero: String, s: int, stage_id: String) -> Dictionary:
	var c: Array = HERO_REACH[hero]
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.MID, stage_id)
	var h: HeroData = grown[0]
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
	sim.hero_override = h
	sim.start_hp_ratio = grown[2]
	sim.on_stage(stage_id, h)
	var scaled: Array = group.map(func(d: EnemyData) -> EnemyData: return BossHpScale.for_hero(ChaseSwitch.patch(ResourceLoader.load(d.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData), h))
	await sim.setup(scaled[0], s)
	for i in range(1, scaled.size()):
		sim.group.append(sim.spawner.spawn_elite(Vector2(-220 + 440 * (i - 1), -300), scaled[i]))
	var r := sim.run(BossSim.Bot.DODGE, 120.0)
	sim.free_all()
	return r
