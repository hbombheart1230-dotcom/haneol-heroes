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
	var s := SmartsLadder.get_default().smarts(1, 0)  # 어려움 1칸 = 똑똑함 2 (사다리)
	assert_int(sim.spawner.difficulty_level).is_equal(s)
	assert_object(sim.spawner.mid_traits).is_not_null()
	assert_int(BossDraw.picks_of(sim.boss.data).size()).is_between(1, BossDraw.draws_for(sim.boss.data.boss_feel.draw_pool, s))
	var first := BossDraw.picks_of(sim.boss.data)[0].draw_name
	sim.free_all()
	var again: BossSim = await _sim(1)  # 같은 씨앗 = 같은 뽑기 (판마다 디스크에서 새로 읽어 자원은 다르니 이름으로)
	assert_str(BossDraw.picks_of(again.boss.data)[0].draw_name).is_equal(first)
	again.free_all()


## 새 칸: 판 결과에 제어 시간·멈춤 최장이 들어간다 (짧게 1초만).
func test_run_reports_b6_counters() -> void:
	var sim: BossSim = await _sim(0)
	var r := sim.run(BossSim.Bot.DODGE, 1.0)
	for k in ["cc_t", "cc_max", "nohit_max"]:
		assert_bool(r.has(k)).override_failure_message(k).is_true()
	assert_bool(r.has("kill_gap_max")).is_false()  # 우두머리 싸움엔 처치 사이 칸이 없다 (물결 StageSim에만)
	sim.free_all()


## 지옥(2): 뽑기 둘, 우두머리 데이터에 단계 하나 더 (extra_phase가 있으면).
func test_hell_level_draws_two() -> void:
	var hard: BossSim = await _sim(1)
	var phases_hard := hard.boss.data.phases.size()
	hard.free_all()
	var hell: BossSim = await _sim(2)
	var s := SmartsLadder.get_default().smarts(2, 0)  # 지옥 1칸 = 똑똑함 3 (사다리)
	assert_int(BossDraw.picks_of(hell.boss.data).size()).is_between(2, BossDraw.draws_for(hell.boss.data.boss_feel.draw_pool, s))
	var feel := hell.boss.data.boss_feel
	assert_object(feel.extra_phase).override_failure_message("한산 대장에 지옥 단계가 없다").is_not_null()
	assert_int(feel.extra_phase_from).is_greater(1)  # 어려움엔 없고 지옥부터
	assert_int(hell.boss.data.phases.size()).is_equal(phases_hard + 1)
	hell.free_all()
