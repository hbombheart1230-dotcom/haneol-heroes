extends GdUnitTestSuite
## 시뮬 한 판을 끝내면 그 판의 무대·영웅 사본이 풀려야 한다 (RunGrowth.end가 점수 시계 고리를 끊는다).
## 고리가 남으면 판마다 ~1.3GB가 남아 full + 시뮬(HH_SEEDS=6)이 메모리 바닥으로 꺼졌다 (A8 2026-11-30).


func test_run_sim_releases_its_run() -> void:
	var st := ResourceLoader.load("res://data/stages/hansan_1592.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	st.hero_hint = "순신"
	var sim := RunSim.new(self)
	await sim.setup_run(st, 11, [], true)
	sim.run_waves(2.0)
	var probe: WeakRef = weakref(sim)
	sim.free_all()
	BossSim.reset_globals()
	sim = null
	st = null
	await get_tree().process_frame
	assert_object(probe.get_ref()).override_failure_message("RunSim이 판 뒤에도 남음 (RefCounted 고리)").is_null()


func test_end_clears_the_score_clock() -> void:
	var g := RunGrowth.new()
	g.feed = ScoreFeed.new(RunProgress.new(RunConfig.new()), null)
	g.feed.clock = func() -> float: return 1.0
	g.feed.active = func() -> bool: return true
	g.end()
	assert_bool(g.feed.clock.is_valid()).is_false()
	assert_bool(g.feed.active.is_valid()).is_false()
