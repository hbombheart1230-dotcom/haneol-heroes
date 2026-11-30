extends GdUnitTestSuite
## 탐침 (보고용, 통합 요청 2026-11-30): 0.4.4 HH_SLOW test_boss_balance_sim이 첫 짝(한산 순신)에서 60분 동안 줄 하나 안 냄.
## 그 짝 하나만, 단계마다 실제 걸린 시간을 찍는다:
##   ① GrownHeroes.take (한산 물결을 성장과 함께 = RunSim.run_waves, 물결 5·6 보통 후반 성질 포함)
##   ② 우두머리 싸움 피하기 (BossSim.run, 3단계 따라치기 포함)  ③ 서툰 봇 (miss 0.3)
## 시뮬 10초마다 [sim-progress] 줄 (BossSim.progress를 켠다): 어느 물결·단계에서 멈추는지, 적·노드 수가 불어나는지.
## 단언 없음. 기본은 건너뜀: HH_STALL_PROBE=1일 때만. 씨앗은 HH_STALL_SEED (기본 11), 영웅·우두머리는 HH_STALL_HERO·HH_STALL_BOSS.
## 이 시험 하나에 30분 제한 (gdUnit 기본 5분으로는 끊긴다).


func after_test() -> void:
	BossSim.reset_globals()
	BossSim.progress = OS.get_environment("HH_PROGRESS") == "1"


func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k)
	return v if v != "" else d


func test_one_matchup_with_timings(timeout := 1800000) -> void:
	if OS.get_environment("HH_STALL_PROBE") != "1":
		assert_bool(true).is_true()
		return
	BossSim.progress = true
	var hero := _env("HH_STALL_HERO", "yi_sun_sin")
	var boss := _env("HH_STALL_BOSS", "hansan")
	var s := int(_env("HH_STALL_SEED", "11"))
	var bal := load("res://tests/test_boss_balance_sim.gd")
	var w0 := Time.get_ticks_msec()
	print("[stall-probe] %s vs %s seed %d: grow start" % [hero, boss, s])
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.BOSS, bal.BOSS_STAGE[boss])
	print("[stall-probe] grow done %.1fs wall, level %d" % [(Time.get_ticks_msec() - w0) / 1000.0, grown[1]])
	for miss in [0.0, 0.3]:
		var c: Array = bal.HEROES[hero]
		var sim := BossSim.new(self)
		sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
		sim.hero_override = grown[0]
		await sim.setup(bal.boss_for(bal.BOSSES[boss], grown[0], 0), s)
		sim.miss_rate = miss
		var b0 := Time.get_ticks_msec()
		var r := sim.run(BossSim.Bot.DODGE, 200.0)
		sim.free_all()
		print("[stall-probe] boss miss %.1f: %s t=%.1f sim, %.1fs wall, phase %d, boss_hp %d, damage %d, max_minions %d" % [miss,
			"WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], (Time.get_ticks_msec() - b0) / 1000.0,
			r["phase"], r["boss_hp"], r["damage"], r["max_minions"]])
	assert_bool(true).is_true()
