extends GdUnitTestSuite
## 난이도 사다리 측정 (사용자 2026-12-01, build/plan/difficulty_structure.md 8-1): 한 전장에서
## 자기 1칸 보통 < 원정 1칸 보통 < 어려움 1칸 < 지옥 1칸 이 차례로 어려워지는지 (SmartsLadder + 원정 수치 한 칸).
## 원정은 영웅을 바꾸지 않고 사다리 몫만 건다 (expedition = true, 수치 단계 +1): 상성 차이를 빼고 적 쪽만 본다.
## 보고만 (단언 없음): [ladder] 줄 — 칸마다 피하는 봇·서툰 봇(예고 20% 놓침) 이김 수, 받은 피해 평균, 판 길이 평균, 진 자리.
## 칸 하나가 약 12판 × 30초라 칸마다 시험 하나 (제한 20분). HH_LADDER_STAGE=<전장 id> (기본 한산).

const SEEDS := [11, 23, 37, 41, 53, 67]
static var STAGE: String = OS.get_environment("HH_LADDER_STAGE") if OS.get_environment("HH_LADDER_STAGE") != "" else "hansan_1592"


func after_test() -> void:
	BossSim.reset_globals()


func test_1_own_normal(timeout := 1200000) -> void:
	await _rung("own_normal", 0, false)


func test_2_expedition_normal(timeout := 1200000) -> void:
	await _rung("expedition_normal", 0, true)


func test_3_hard(timeout := 1200000) -> void:
	await _rung("hard", 1, false)


func test_4_hell(timeout := 1200000) -> void:
	await _rung("hell", 2, false)


func _run(s: int, miss: float, level: int, away: bool) -> Dictionary:
	var sim := RunSim.new(self)
	sim.use_hazards = true
	sim.level = level
	sim.expedition = away
	var st := ResourceLoader.load("res://data/stages/%s.tres" % STAGE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	await sim.setup_run(st, s)
	var tier := SmartsLadder.get_default().tier(sim.map_step, away)
	if tier > 0:
		sim.veteran(0, tier)
	var r := sim.run_full(miss)
	r["smarts"] = sim.smarts()
	r["tier"] = tier
	sim.free_all()
	return r


static func _taken(r: Dictionary) -> int:
	var n := 0
	for k in r.get("by_wave", {}):
		n += int(r["by_wave"][k])
	return n


func _rung(tag: String, level: int, away: bool) -> void:
	var line := ""
	for miss in [0.0, BossSim.SLOPPY_MISS]:
		var wins := 0
		var taken := 0
		var total := 0.0
		var died: Array = []
		var s_tier := ""
		for s in SEEDS:
			var r: Dictionary = await _run(s, miss, level, away)
			wins += 1 if r["won"] else 0
			taken += _taken(r)
			total += float(r["total"])
			if str(r["died_in"]) != "":
				died.append(str(r["died_in"]))
			s_tier = "s%d t%d" % [r["smarts"], r["tier"]]
			print("[ladder-run] %s %s %s seed %d: %s taken %d total %.1f%s" % [STAGE, tag, "dodge" if miss == 0.0 else "sloppy", s,
				"WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), _taken(r), r["total"],
				(" in " + str(r["died_in"])) if str(r["died_in"]) != "" else ""])
		line += " | %s %s: wins %d/6, taken avg %d, time avg %.0fs, died %s" % [s_tier, "dodge" if miss == 0.0 else "sloppy",
			wins, taken / SEEDS.size(), total / SEEDS.size(), str(died)]
	print("[ladder] %s %s%s" % [STAGE, tag, line])
	assert_bool(true).is_true()
