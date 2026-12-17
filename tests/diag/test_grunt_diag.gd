extends GdUnitTestSuite

func after_test() -> void:
	BossSim.reset_globals()

func test_hansan_grunts() -> void:
	var st := ResourceLoader.load("res://data/stages/hansan_1592.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var sim := StageSim.new(self)
	sim.contact = false
	await sim.setup_stage(st, 11)
	EnemyAttack.windups_started = 0
	var r := sim.run_waves()
	print("[diag] ", StageSim.stage_line("hansan", r))
	print("[diag] windups_started=", EnemyAttack.windups_started, " active=", EnemyAttack.active_windups, " max=", EnemyAttack.max_concurrent)
	print("[diag] by=", r.get("by"))
	sim.free_all()
