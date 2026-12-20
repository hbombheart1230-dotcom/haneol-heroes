extends GdUnitTestSuite
## 게임·시뮬 견주기의 시뮬 쪽 (시뮬 점검 2026-12-02, build/plan/sim_audit.md). HH_VS=1일 때만 돈다 (보고만, 단언 없음).
## 진짜 게임 판(tools/sim/game_autopilot.gd, [vs-game])과 같은 전장·씨앗·놓침으로 RunSim 한 판 전체를 돌려 [vs-sim] 줄.
## 같은 조건: 보통, 자기 전장, 판 안 성장 켬(첫 장 고르기), 장치 켬, 접촉 켬, 같은 봇. 다른 점(게임에만 있는 것)이 견줄 대상.
## env: HH_AP_STAGE·HH_AP_SEEDS·HH_AP_MISS (autopilot과 같은 이름). 시뮬에 탕약 항아리가 생기면(강화 카드 세션 test/sim-match) potions도 센다.


class VsRunSim extends RunSim:
	var tally := VsTally.new()

	func _sample(list: Array) -> void:
		super._sample(list)
		if tally.spawner == null:
			tally.spawner = spawner  # 화면 밖 기준 = sim_human (카메라 없으면 미측정)
		tally.wave = _wave_key()
		tally.tick(list, player)


func after_test() -> void:
	BossSim.reset_globals()


func _list(name: String, fallback: Array) -> Array:
	if name == "HH_AP_SEEDS" and OS.get_environment("HH_AP_SEED_BASE") != "":  # autopilot과 같은 씨앗 (base + 7k)
		var base := int(OS.get_environment("HH_AP_SEED_BASE"))
		var n := int(OS.get_environment("HH_AP_SEED_N")) if OS.get_environment("HH_AP_SEED_N") != "" else 12
		return range(n).map(func(k: int) -> float: return float(base + 7 * k))
	var v := OS.get_environment(name).replace(",", "_")  # 클라우드 hh_env 값엔 쉼표를 못 쓴다
	if v == "":
		return fallback
	return Array(v.split("_", false)).map(func(x: String) -> float: return float(x))


func test_vs_sim_report(timeout := 3600000) -> void:
	if OS.get_environment("HH_VS") != "1":
		assert_bool(true).is_true()
		return
	var stage := OS.get_environment("HH_AP_STAGE") if OS.get_environment("HH_AP_STAGE") != "" else "hansan_1592"
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	var old_size := get_tree().root.size
	if OS.get_environment("HH_VS_PORTRAIT") == "1" or OS.get_environment("HH_AP_PORTRAIT") == "1":
		get_tree().root.size = Vector2i(720, 1280)  # 세로 폰 (autopilot plan portrait와 같게)
	if OS.get_environment("HH_AP_LEARNED") != "":
		SimDodge.LEARNED = OS.get_environment("HH_AP_LEARNED") == "1"
	var kinds: Array = [false, true] if OS.get_environment("HH_VS_BOTH") == "1" else [SimWorld.OLD]  # HH_VS_BOTH=1: 점검 후·전 시뮬을 한 번에 ([vs-sim]·[vs-simold])
	for old: bool in kinds:
		SimWorld.OLD = old
		for hero in (OS.get_environment("HH_AP_HERO").split("-", false) if OS.get_environment("HH_AP_HERO") != "" else PackedStringArray([""])):
			await _all(st, stage, "simold" if old else "sim", hero)  # HH_AP_HERO = 영웅 id, 여럿이면 - 로 (빈 칸 = 전장 주인)
	SimWorld.OLD = OS.get_environment("HH_SIM_OLD") == "1"
	get_tree().root.size = old_size
	SimDodge.LEARNED = OS.get_environment("HH_LEARNED") != "0"  # 기본값 그대로 (sim_dodge.gd: != "0"); 다른 sim에 배우는 봇이 남지 않게
	assert_bool(true).is_true()


## 씨앗: HH_AP_SEED_BASE + HH_AP_SEED_N (base + 7k, autopilot과 같은 식) 또는 HH_AP_SEEDS.
func _seeds() -> Array:
	if OS.get_environment("HH_AP_SEED_BASE") != "":
		var base := int(OS.get_environment("HH_AP_SEED_BASE"))
		var n := int(OS.get_environment("HH_AP_SEED_N")) if OS.get_environment("HH_AP_SEED_N") != "" else 12
		return range(n).map(func(k: int) -> float: return float(base + 7 * k))
	return _list("HH_AP_SEEDS", [11, 23, 37])


func _all(st: StageTheme, stage_id: String, kind: String, hero: String = "") -> void:
	var stage := "%s/%s" % [stage_id, StageSim.hero_entry(st, hero)[0]]  # 줄의 전장 칸에 영웅도 (autopilot과 같게)
	for m in _list("HH_AP_MISS", [0.0, 0.2]):
		for s in _seeds():
			var sim := VsRunSim.new(self)
			sim.hero_pick = hero
			sim.use_hazards = true
			sim.level = maxi(["normal", "hard", "hell"].find(OS.get_environment("HH_AP_DIFFICULTY")), 0) if OS.get_environment("HH_AP_DIFFICULTY") != "" 				else int(OS.get_environment("HH_AP_LEVEL"))  # 0 보통·1 어려움·2 지옥 (autopilot difficulty와 맞춘다)
			await sim.setup_run(st, int(s), [], true)
			var pots := [0]
			var jars: Variant = sim.get(&"jars")  # test/sim-match의 항아리 (없으면 null)
			if jars is BreakableField:
				(jars as BreakableField).potion_taken.connect(func(_p: Vector2, _n: int) -> void: pots[0] += 1)
			if s == _seeds()[0] and m == _list("HH_AP_MISS", [0.0])[0]:
				print("[vs-%s] view half %s (게임 세로 폰 360/1.09 × 640/1.09 = 330 × 587)" % [kind, str(SpawnPlace.view_half(sim.spawner))])
			var r := sim.run_full(float(m))
			var out := {"result": "WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), "total": r["total"],
				"boss_at": r["wave_time"] if float(r["boss_time"]) > 0.0 or r["won"] else -1.0, "boss": r["boss_time"],
				"hp": sim.player.health.current, "max_hp": sim.player.health.max, "level": r["level"], "potions": pots[0],
				"hops": r.get("zone_hops", -1), "died": r["died_in"], "_meta": {"mode": kind, "diff": ["normal", "hard", "hell"][clampi(sim.level, 0, 2)],
				"view": "%dx%d" % [get_tree().root.size.x, get_tree().root.size.y], "speed": "-", "limit": "-", "cards": "first"}}
			sim.tally.write(out)
			print(VsTally.line(kind, stage, float(m), int(s), out) + " | picks %s" % ", ".join(r["picks"]))
			print(sim.tally.hits_line(kind, stage, float(m), int(s)))
			print(sim.tally.waves_line(kind, stage, float(m), int(s)))
			var dl := sim.tally.death_line(kind, stage, float(m), int(s))
			if dl != "":
				print(dl)
			sim.free_all()
