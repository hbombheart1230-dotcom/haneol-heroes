extends GdUnitTestSuite
## 걷기 이득 재기 (사용자 2026-12-01 W1 순서 ①): 같은 씨앗으로 '걷는 봇'(피할 때만 내닫음)과 '내닫는 봇'(내닫기가 가득 차면
## 하나를 써서 가까운 적에게 내닫아 침)을 네 무대 물결에 돌려 [walk-dash] 줄로 남긴다. 판정 없음 (지금 상태를 재는 보고).
## 잴 것: 물결 깬 시각(보스 등장), 처치/분, 받은 피해, 걷는 시간 몫, 내닫기/분.
## 접촉 피해는 끈다 (봇은 둘러싸여도 제자리라 접촉이 지나치게 크다, test_stage_sim과 같은 까닭).
## HH_SEEDS=6이면 씨앗 여섯. 무겁다 (sim 층, 클라우드에서).

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
static var SEEDS: Array = [11, 23, 37, 41, 53, 67] if OS.get_environment("HH_SEEDS") == "6" else [11, 23, 37]


func after_test() -> void:
	BossSim.reset_globals()


func _run(id: String, s: int, dasher: bool) -> Dictionary:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var sim := StageSim.new(self)
	sim.contact = false
	sim.dash_attack = dasher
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
		for s in SEEDS:
			var w: Dictionary = await _run(id, s, false)
			print(line(id, s, "walker", w))
			var d: Dictionary = await _run(id, s, true)
			print(line(id, s, "dasher", d))
			assert_bool(w["boss"] or w["lost"] or w["time"] > 0.0).is_true()  # 판이 돌았는지만
			var per_min := func(r: Dictionary) -> float: return float(r.get("dashes", 0)) / maxf(float(r["time"]), 0.1)
			assert_float(per_min.call(d)).override_failure_message("%s %d" % [id, s]).is_greater_equal(per_min.call(w))  # 내닫는 봇이 더 자주 내닫는다 (판 길이가 달라 수가 아니라 분당)
