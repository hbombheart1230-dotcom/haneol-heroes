class_name LadderRun
extends RefCounted
## 난이도 사다리 측정 한 칸 (tests/test_ladder_sim.gd·test_ladder_hard_sim.gd, 사용자 2026-12-01 difficulty_structure.md 8-1).
## 칸 = 난이도 level + 원정 여부 + 판 밖 성장 n (원정은 실제처럼 성장한 영웅: 그 시점에 깼을 전장 수) + 흩어짐 끔(확인용).
## 원정도 같은 영웅(전장 주인)으로 잰다: 상성은 빼고 사다리 몫(똑똑함 +1, 수치 한 칸)과 성장만 본다.
## 보고: [ladder] 줄 — 피하는 봇·서툰 봇(예고 20% 놓침) 이김 수, 받은 피해 평균, 판 길이 평균, 우두머리까지 간 수, 진 자리.
## 사다리 자 (사용자 2026-12-01 '가'): 피하는 봇 받은 피해 평균 + 서툰 봇 우두머리까지 간 비율 (서툰 봇 이김 수는 우두머리 벽에 걸려
## 칸 차이를 못 본다).

const ALL_SEEDS := [11, 23, 37, 41, 53, 67, 71, 83, 97, 101, 113, 127]
## HH_LADDER_SEEDS=n이면 앞 n개만 (한산 숙련 봇 칸은 24판이 클라우드 시간 한도에 걸려 끊겼다, 종료 143).
static var SEEDS: Array = ALL_SEEDS.slice(0, int(OS.get_environment("HH_LADDER_SEEDS"))) if OS.get_environment("HH_LADDER_SEEDS") != "" else ALL_SEEDS
## HH_LADDER_ONLY=<칸 이름>이면 그 칸만 (나머지는 바로 끝). 한 프로세스에 칸 셋(72판)을 돌리면 클라우드에서 20분쯤 뒤
## 아무 출력 없이 끊겼다 (종료 143, 2026-12-01) — 칸마다 따로 부른다.
static var ONLY: String = OS.get_environment("HH_LADDER_ONLY")
static var STAGE: String = OS.get_environment("HH_LADDER_STAGE") if OS.get_environment("HH_LADDER_STAGE") != "" else "hansan_1592"
## 숙련 봇 사다리 (2026-12-01 메인): 판 안 성장은 RunSim.DEFAULT_GROW(기본 켬)를 따르고, HH_LADDER_GROW=1/0으로 덮는다.
## HH_BOT=skilled면 잘하는 봇 (SimSkilled: 반격·내닫아 치기·패 고르기). HH_LADDER_MISS=0.3이면 서툰 봇이 예고를 그만큼 놓침.
static var GROW: bool = RunSim.DEFAULT_GROW if OS.get_environment("HH_LADDER_GROW") == "" else OS.get_environment("HH_LADDER_GROW") == "1"
static var MISS: float = float(OS.get_environment("HH_LADDER_MISS")) if OS.get_environment("HH_LADDER_MISS") != "" else BossSim.SLOPPY_MISS
## HH_BIG_HIT_OFF=1이면 큰 한 방을 끈다 (전·후 비교용: 읽어 둔 BigHitData의 문턱을 아주 높게).
static func _big_hit_switch() -> void:
	if OS.get_environment("HH_BIG_HIT_OFF") == "1":
		var d := load("res://data/combat/big_hit.tres") as BigHitData  # BigHit.DATA(preload)와 같은 캐시 사본 — const에는 못 씀
		d.min_damage = 1 << 30  # 그 프로세스 동안 (사다리 sim은 칸마다 따로 부른다)


static func _stage(no_scatter: bool) -> StageTheme:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	if no_scatter:
		for w: WaveData in st.waves.waves:
			var list: Array = w.enemies.duplicate()
			for f: FormationData in w.formations + w.smarts_formations:
				list.append(f.member)
			for e: EnemyData in list:
				var keep: Array[EnemyTraitData] = []
				for t in e.traits:
					if t and t.kind != EnemyTraitData.Kind.SCATTER:
						keep.append(t)
				e.traits = keep
	return st


static func run(suite: GdUnitTestSuite, s: int, miss: float, level: int, away: bool, growth: int, no_scatter: bool) -> Dictionary:
	var sim := RunSim.new(suite)
	sim.use_hazards = true
	sim.level = level
	sim.expedition = away
	await sim.setup_run(_stage(no_scatter), s, [], GROW)
	SimSkilled.count(sim.caster)
	var tier := SmartsLadder.get_default().tier(sim.map_step, away)
	if tier > 0 or growth > 0:
		sim.veteran(growth, tier)
	if growth > 0:  # 성장 판(RunGrowth) 없이 체력도 (GrowthApply는 영웅 사본이 없으면 피해 배율만)
		var old := sim.player.health.max
		sim.player.health.max = maxi(roundi(old * HeroGrowth.load_default().hp_mult(growth)), 1)
		sim.player.health.current = sim.player.health.max
		sim._hp_prev = sim.player.health.current
	var r := sim.run_full(miss)
	r["smarts"] = sim.smarts()
	r["tier"] = tier
	sim.free_all()
	GrowthApply.reset()
	return r


static func taken(r: Dictionary) -> int:
	var n := 0
	for k in r.get("by_wave", {}):
		n += int(r["by_wave"][k])
	return n


static func rung(suite: GdUnitTestSuite, tag: String, level: int, away: bool = false, growth: int = 0, no_scatter: bool = false) -> void:
	if ONLY != "" and ONLY != tag:
		return
	var line := ""
	_big_hit_switch()
	for miss in [0.0, MISS]:
		var wins := 0
		var tk := 0
		var total := 0.0
		var reached := 0
		var died: Array = []
		var s_tier := ""
		var who := "dodge" if miss == 0.0 else "sloppy"
		for s in SEEDS:
			var r: Dictionary = await run(suite, s, miss, level, away, growth, no_scatter)
			wins += 1 if r["won"] else 0
			tk += taken(r)
			total += float(r["total"])
			reached += 1 if float(r.get("boss_time", 0.0)) > 0.0 or r["won"] else 0
			if str(r["died_in"]) != "":
				died.append(str(r["died_in"]))
			s_tier = "s%d t%d g%d" % [r["smarts"], r["tier"], growth]
			print("[ladder-run] %s %s %s seed %d: %s taken %d total %.1f boss %.1f level %d stun %.0f%%%s" % [STAGE, tag, who, s,
				"WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), taken(r), r["total"], r.get("boss_time", 0.0), r.get("level", 1),
				float(r.get("boss_stun", 0.0)) * 100.0, (" in " + str(r["died_in"])) if str(r["died_in"]) != "" else ""])
		line += " | %s %s: wins %d/%d, taken avg %d, time avg %.0fs, reached boss %d/%d, died %s" % [s_tier, who, wins, SEEDS.size(),
			tk / SEEDS.size(), total / SEEDS.size(), reached, SEEDS.size(), str(died)]
	print("[ladder] %s %s%s%s" % [STAGE, tag, " (grow, %s bot, miss %.0f%%)" % ["skilled" if SimSkilled.on else "plain", MISS * 100.0] if GROW else "", line])
