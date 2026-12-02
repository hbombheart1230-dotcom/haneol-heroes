extends GdUnitTestSuite
## 측정 전용 (메인 2026-12-03): 지옥 우두머리를 무엇이 세게 만드는지 — 지옥에서 켜지는 것을 하나씩 끄고(HellOff) 이김률·받은 피해.
## 우두머리만: 그 무대 물결을 거쳐 성장한 영웅(GrownHeroes), 시작 체력 가득, 놓침 20%(SLOPPY_MISS), 난이도 지옥(level 2), 피하는 봇.
## 무대 HH_HELL_STAGE (hansan·manchuria·gyeongbok·chochung, 한 실행에 하나 = 러너 하나), 씨앗 수 HH_HELL_SEEDS (기본 3), 영웅 HH_HELL_HEROES.
## 줄: [hell-run] 판마다, [hell-off] 설정마다 요약. 단언 없음 (측정).

const STAGES := {
	"hansan": ["res://data/enemies/waegun_commander.tres", "hansan_1592"],
	"manchuria": ["res://data/enemies/boss_general.tres", "manchuria_395"],
	"gyeongbok": ["res://data/enemies/jurchen_chieftain.tres", "gyeongbokgung_1433"],
	"chochung": ["res://data/enemies/cc_frog.tres", "chochungdo"],
}
const HEROES := {"yi_sun_sin": [90.0, 170.0], "gwanggaeto": [110.0, 200.0], "sejong": [280.0, 520.0], "shin_saimdang": [150.0, 240.0]}
const SEED_LIST := [11, 23, 37, 41, 53, 67, 71, 83, 97, 101, 113, 127]
## 끄는 설정 (빈 것 = 지옥 그대로, all = 모두 끔 ≈ 보통).
const CONFIGS := ["", "draw", "extra", "follow", "levels", "smarts", "tell", "bighit", "roar", "mode",
	"draw,extra,follow,levels,smarts,mode"]


func before() -> void:
	ChaseSwitch.apply_env()


func after() -> void:
	ChaseSwitch.restore()
	HellOff.off = HellOff._env()
	HellOff.restore()


func after_test() -> void:
	BossSim.reset_globals()


func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k)
	return v if v != "" else d


func _fight(stage: String, hero: String, s: int) -> Dictionary:
	var b: Array = STAGES[stage]
	var c: Array = HEROES[hero]
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.BOSS, b[1])
	var h: HeroData = grown[0]
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
	sim.hero_override = h
	sim.start_hp_ratio = 1.0  # 시작 체력 가득 (보스 세션 조건)
	sim.level = 2  # 지옥
	sim.on_stage(b[1], h)
	var d := ChaseSwitch.patch(ResourceLoader.load(b[0], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData)
	var curve := ResourceLoader.load("res://data/difficulty/curve.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as DifficultyCurve
	var tier := SmartsLadder.get_default().tier(sim.map_step, sim.expedition)  # 게임 StageApply 단계 (지도 칸·원정, 난이도는 안 봄)
	await sim.setup(curve.scaled(BossHpScale.for_hero(SummonOverride.apply(d), h), tier), s)
	sim.miss_rate = BossSim.SLOPPY_MISS
	var r := sim.run(BossSim.Bot.DODGE, 240.0)
	r["hp_max"] = sim.player.health.max
	sim.free_all()
	return r


func test_hell_boss_ablation() -> void:
	var stage := _env("HH_HELL_STAGE", "hansan")
	var n := int(_env("HH_HELL_SEEDS", "3"))
	var heroes := _env("HH_HELL_HEROES", ",".join(HEROES.keys())).split(",", false)
	var only := OS.get_environment("HH_HELL_CONFIGS")  # 예: "|draw|mode" (| 로 나눔, 빈 칸 = 그대로)
	var configs: Array = CONFIGS if only == "" else Array(only.split("|"))
	var sum: PackedStringArray = []
	for cfg: String in configs:
		HellOff.off = PackedStringArray(cfg.split(",", false))
		HellOff.patch_shared()
		var wins := 0
		var runs := 0
		var dmg := 0.0
		var per := {}
		for hero in heroes:
			var hw := 0
			for s in SEED_LIST.slice(0, n):
				var r := await _fight(stage, hero, s)
				runs += 1
				var won: bool = r["won"]
				wins += 1 if won else 0
				hw += 1 if won else 0
				var share := float(r["damage"]) / maxf(float(r["hp_max"]), 1.0)
				dmg += share
				print("[hell-run] %s off=%s %s seed %d: %s %.1fs, damage %d (%.2f hp), boss hp %d, phase %d, by %s" % [stage,
					cfg if cfg != "" else "-", hero, s, "WIN" if won else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"],
					r["damage"], share, r["boss_hp"], r["phase"], str(r["by"])])
			per[hero] = "%d/%d" % [hw, n]
		HellOff.restore()
		var line := "[hell-off] %s off=%-40s win %d/%d (%.0f%%), damage %.2f hp, per hero %s" % [stage, cfg if cfg != "" else "-",
			wins, runs, 100.0 * wins / maxf(runs, 1), dmg / maxf(runs, 1), str(per)]
		print(line)
		sum.append(line)
	print("\n".join(sum))
