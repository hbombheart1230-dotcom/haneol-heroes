extends SceneTree
## 시뮬(RunSim) 한 판 전체의 부르기 셈 (12-24, sim/call-clock-29): 막힌 부르기 다시 시도가 시뮬에서도 도는지, 승패·피해가 얼마나 달라지는지 전후로.
## 줄: [call-clock] 전장 miss m seed s: 결과 … formations {wave, boss, mid, dropped, retry}. env HH_AP_SEED_BASE·HH_AP_SEED_N, HH_AP_MISS (_로 여럿).

const STAGES := ["hansan_1592", "manchuria_395", "myeongnyang_1597", "silla_relief_400", "gyeongbokgung_1433", "mukpodo_garden"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var host := Node2D.new()
	root.add_child(host)
	await physics_frame
	var base := int(OS.get_environment("HH_AP_SEED_BASE"))
	var n := int(OS.get_environment("HH_AP_SEED_N"))
	for id: String in STAGES:
		for k in n:
			for m in OS.get_environment("HH_AP_MISS").split("_", false):
				var s := base + 7 * k
				var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
				var sim := RunSim.new(host)
				await sim.setup_run(st, s, [], true)
				var r := sim.run_full(float(m))
				print("[call-clock] %s miss %s seed %d: %s waves %.1f boss %.1f damage %d by_boss %d formations %s" % [id, m, s,
					"WIN" if r["won"] else ("LOSE " + str(r["died_in"]) if r["lost"] else "TIMEOUT"), r["wave_time"], r["boss_time"], RunSim.taken(r),
					int((r["by_wave"] as Dictionary).get("boss", 0)), JSON.stringify(r["formations"])])
				sim.free_all()
				await physics_frame
	print("[call-clock-end] done")
	BossSim.reset_globals()
	quit(0)
