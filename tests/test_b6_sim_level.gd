extends GdUnitTestSuite
## B6 준비 (build/plan/b6_plan.md 2절 1번): 시뮬에 난이도 단계를 게임과 같은 길로 건다 (BossSim.level).
## 보통(0)은 예전과 똑같고 (뽑기 0, 중간 성질 없음), 어려움(1)은 우두머리 뽑기 하나·중간 우두머리 성질·잡몹 성질 단계.

const COMMANDER := "res://data/enemies/waegun_commander.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _sim(level: int) -> BossSim:
	var sim := BossSim.new(self)
	sim.level = level
	await sim.setup(ResourceLoader.load(COMMANDER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData, 11)
	return sim


func test_normal_level_is_unchanged() -> void:
	var sim: BossSim = await _sim(0)
	assert_int(sim.spawner.difficulty_level).is_equal(0)
	assert_object(sim.spawner.mid_traits).is_null()
	assert_int(BossDraw.picks_of(sim.boss.data).size()).is_equal(0)
	sim.free_all()


func test_hard_level_draws_and_sets_traits() -> void:
	var sim: BossSim = await _sim(1)
	assert_int(sim.spawner.difficulty_level).is_equal(1)
	assert_object(sim.spawner.mid_traits).is_not_null()
	assert_int(BossDraw.picks_of(sim.boss.data).size()).is_equal(1)
	var first := BossDraw.picks_of(sim.boss.data)[0].draw_name
	sim.free_all()
	var again: BossSim = await _sim(1)  # 같은 씨앗 = 같은 뽑기 (판마다 디스크에서 새로 읽어 자원은 다르니 이름으로)
	assert_str(BossDraw.picks_of(again.boss.data)[0].draw_name).is_equal(first)
	again.free_all()


## 새 칸: 판 결과에 제어 시간·멈춤 최장이 들어간다 (짧게 1초만).
func test_run_reports_b6_counters() -> void:
	var sim: BossSim = await _sim(0)
	var r := sim.run(BossSim.Bot.DODGE, 1.0)
	for k in ["cc_t", "cc_max", "nohit_max", "kill_gap_max"]:
		assert_bool(r.has(k)).override_failure_message(k).is_true()
	sim.free_all()
