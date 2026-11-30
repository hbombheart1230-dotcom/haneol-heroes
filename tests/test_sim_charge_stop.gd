extends GdUnitTestSuite
## 봇 4번 모으기(SimCharge)는 판(run)이 끝나면 쥔 것을 놓는다: 다음 판이 IDLE(손으로 움직임)이면 영웅이 모으는 자세로 묶이지 않게
## (통합 2026-12-01, test_boss_chase_report kite gap).

const YI := "res://data/heroes/yi_sun_sin.tres"


func after_test() -> void:
	BossSim.reset_globals()


func test_held_charge_is_dropped_when_run_ends() -> void:
	var d := ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	var sim := BossSim.new(self)
	sim.use_hero(YI, 90.0, 170.0)
	await sim.setup(d, 11)
	sim.player.global_position = sim.boss.global_position + Vector2(0, 600)  # 멀어서 길게 모은다
	sim.charge._hold_left = -1.0
	var was := SimCharge.ENABLED
	SimCharge.ENABLED = true
	sim.run(BossSim.Bot.DODGE, 0.2)
	SimCharge.ENABLED = was
	assert_bool(sim.charge.holding()).is_false()
	assert_bool(sim.caster.is_gesture_charging()).is_false()
	sim.free_all()
