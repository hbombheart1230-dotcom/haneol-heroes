extends GdUnitTestSuite
## 시뮬이 게임과 다르게 돌던 곳 고침 (build/plan/sim_parity_12-03.md 2절): 칼 닿는 시각 #6, 내닫기 마지막 틀 접촉 #7.


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


## #6: 시뮬 영웅도 게임처럼 시트 접점(HeroContact)을 가진다 → 순신 칼이 게임과 같은 시각(0.125초)에 닿는다.
func test_sim_hero_has_sheet_contact() -> void:
	var sim := BossSim.new(self)
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11)
	assert_object(sim.player.contact).is_not_null()
	var bite := sim.player.hero.blade_bite
	if bite and bite.enabled:
		var d := AttackTiming.melee_delay_for(sim.atk)
		assert_float(d).override_failure_message("칼 닿는 시각 %.3f (접점 없이 시트로 재면 0.15)" % d).is_less(0.14)
	sim.free_all()


## #7: 내닫는 틀(마지막 틀 포함)에는 시뮬 접촉 피해도 0 — 게임 player.gd dash_frame과 같게. 내닫지 않으면 그대로 맞는다.
func test_no_contact_on_dash_frame() -> void:
	var sim := BossSim.new(self)
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11)
	var e: Enemy = sim.spawner.spawn_at(load("res://data/enemies/waegun_soldier.tres") as EnemyData, sim.player.global_position)
	e.contact_damage = 10
	e.global_position = sim.player.global_position  # 몸이 겹침
	var hp := sim.player.health.current
	sim.dash_frame = true
	SimWorld.tick_world(sim, [e], {"by": {}})
	assert_int(sim.player.health.current).override_failure_message("내닫는 틀엔 접촉 0").is_equal(hp)
	sim.dash_frame = false
	SimWorld.tick_world(sim, [e], {"by": {}})
	assert_int(sim.player.health.current).override_failure_message("내닫지 않으면 맞음").is_less(hp)
	sim.free_all()


## #7 차례: 내닫는 중인지는 영웅 틱 **전에** 잰다 (뒤에 재면 마지막 틀이 거짓 — 고친 버그). 모든 손 루프.
func test_dash_frame_sampled_before_player_tick() -> void:
	for path in ["res://tests/boss_sim.gd", "res://tests/stage_sim.gd", "res://tests/horde_sim.gd", "res://tests/test_lane_flanks_sim.gd"]:
		var src := FileAccess.get_file_as_string(path)
		var tick := src.find("player._physics_process(DT)")
		var mark := src.rfind("dash_frame = ", tick)
		assert_bool(tick > 0 and mark > 0 and mark < tick).override_failure_message(path).is_true()
		assert_bool(src.substr(mark, tick - mark).count("
") <= 1).override_failure_message("%s: 영웅 틱 바로 앞에서" % path).is_true()
