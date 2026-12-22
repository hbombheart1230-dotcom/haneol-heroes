extends GdUnitTestSuite
## 광폭은 늘 체력을 refill_to(50%)까지 되채운다 (사용자 12-22): 그래서 광폭이 절정 필살 문턱(pilsal_frenzy_line 0.15) 아래에서
## 켜져도 채운 뒤 문턱 위에 올라 필살 시계가 돈다 (BossPilsalClock, main 12-23). 모든 전장 대장, 가장 늦은 시점 10%.


func after_test() -> void:
	BossSim.reset_globals()


func test_every_boss_refills_past_the_climax_line() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	add_child(sp)
	sp.set_physics_process(false)
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	sp.target = target
	sp.horde_enabled = false
	var want := FrenzyRoll.data().refill_to
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var data := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
		var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
		e.set_physics_process(false)
		assert_bool(FrenzyRoll.applies(e)).override_failure_message("%s: 뽑기 광폭이 안 걸림" % sid).is_true()
		e.set_meta(FrenzyRoll.LINE, 0.1)
		e.health.current = FrenzyRoll.floor_hp(0.1, e.health.max)
		assert_bool(BossFrenzy.check(e, e.health.percent())).override_failure_message(sid).is_true()
		var left := 600
		while e.has_meta(BossFrenzyRoar.ROAR) and left > 0:
			BossFrenzyRoar.tick(e, 0.1)
			left -= 1
		print("[refill] %s %.3f" % [sid, e.health.percent()])
		assert_float(e.health.percent()).override_failure_message("%s %.3f" % [sid, e.health.percent()]).is_greater_equal(want - 0.002)
		var frame := BossFrame.of(e)
		if frame:
			assert_float(frame.pilsal_frenzy_line).override_failure_message(sid).is_less(want)
		e.free()
