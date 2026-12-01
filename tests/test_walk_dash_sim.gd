extends GdUnitTestSuite
## 걷기 이득 재기 (사용자 2026-12-01 W1): 같은 씨앗으로 봇 셋을 네 무대 물결에 돌려 [walk-dash] 줄로 남긴다 (보고, 판정은 내닫기 빈도만).
##   walker  : 걷는 봇 — 피할 때만 내닫음
##   dasher  : 걷다 내닫는 봇 — 내닫기가 가득 차면 하나로 가까운 적에게 (그 사이엔 걸어서 걸음 기운이 참)
##   spammer : 내닫기만 마구 쓰는 봇 — 하나라도 있으면 바로 (핵심 질문: 걷다 내닫기가 내닫기만보다 나은가)
## 잴 것: 물결 깬 시각(보스 등장), 처치/분, 받은 피해, 걷는 시간 몫, 내닫기/분.
## 접촉 피해는 끈다 (봇은 둘러싸여도 제자리라 접촉이 지나치게 크다, test_stage_sim과 같은 까닭). 무겁다 (sim 층, 클라우드에서).

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
## HH_SEEDS=6 또는 12 (만주 흔들림 확인), HH_ONLY_STAGE=<무대 id>면 그 무대만.
static var SEEDS: Array = ([11, 23, 37, 41, 53, 67, 71, 83, 97, 101, 113, 127] if OS.get_environment("HH_SEEDS") == "12" 	else ([11, 23, 37, 41, 53, 67] if OS.get_environment("HH_SEEDS") == "6" else [11, 23, 37]))
static var ONLY: String = OS.get_environment("HH_ONLY_STAGE")


func after_test() -> void:
	BossSim.reset_globals()


## bot: 0 걷는 봇, 1 걷다 내닫는 봇 (가득 차면), 2 내닫기만 마구 쓰는 봇 (하나라도 있으면).
func _run(id: String, s: int, bot: int) -> Dictionary:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var sim := StageSim.new(self)
	sim.contact = false
	sim.dash_attack = bot >= 1
	sim.dash_spam = bot == 2
	await sim.setup_stage(st, s)
	var r := sim.run_waves()
	sim.free_all()
	return r


static func line(id: String, s: int, bot: String, r: Dictionary) -> String:
	var t := maxf(float(r["time"]), 0.1)
	return "[walk-dash] %s seed %d %s: %s at %.1fs, kills %d (%.1f/min), damage %d, walk %.0f%%, dashes %d (%.1f/min)" % [
		id, s, bot, "BOSS" if r["boss"] else ("LOSE" if r["lost"] else "TIMEOUT"), t, int(r.get("kills", 0)),
		float(r.get("kills", 0)) / t * 60.0, r["damage"], float(r.get("walk_t", 0.0)) / t * 100.0,
		int(r.get("dashes", 0)), float(r.get("dashes", 0)) / t * 60.0]


func test_walker_vs_dasher_report() -> void:
	for id in STAGES:
		if ONLY != "" and id != ONLY:
			continue
		for s in SEEDS:
			var w: Dictionary = await _run(id, s, 0)
			print(line(id, s, "walker", w))
			var d: Dictionary = await _run(id, s, 1)
			print(line(id, s, "dasher", d))
			var x: Dictionary = await _run(id, s, 2)
			print(line(id, s, "spammer", x))
			if w["lost"] or d["lost"] or x["lost"]:
				continue  # 일찍 진 판은 길이가 짧아 빈도 비교가 뜻이 없다 (경복궁 41 등)
			var per_sec := func(r: Dictionary) -> float: return float(r.get("dashes", 0)) / maxf(float(r["time"]), 0.1)
			assert_float(per_sec.call(d)).override_failure_message("%s %d" % [id, s]).is_greater_equal(per_sec.call(w))  # 내닫는 봇이 더 자주 내닫는다 (판 길이가 달라 수가 아니라 초당)
			assert_float(per_sec.call(x)).override_failure_message("%s %d spam" % [id, s]).is_greater_equal(per_sec.call(d) * 0.9)  # 마구 쓰는 봇이 가장 자주
		if not SEEDS.is_empty():  # 같은 씨앗 두 번 = 같은 판 (결정적인지)
			var a: Dictionary = await _run(id, SEEDS[0], 1)
			var b: Dictionary = await _run(id, SEEDS[0], 1)
			assert_float(float(a["time"])).override_failure_message(id).is_equal(float(b["time"]))
			assert_int(int(a.get("kills", 0))).override_failure_message(id).is_equal(int(b.get("kills", 0)))
