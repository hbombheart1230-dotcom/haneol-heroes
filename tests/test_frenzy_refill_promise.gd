extends GdUnitTestSuite
## 광폭 절정 필살(pilsal_frenzy_line 0.15)은 광폭이 어디서 켜지든 닿아야 한다 (BossPilsalClock, main 12-23).
## 두 길: 설정 → 시험 '광폭 시점' 지금(기본, 채움 없음)은 켜지는 문턱 frenzy_at이 0.15 위, 무작위(10~50%)는 refill_to(50%)까지 되채움.


func before_test() -> void:
	var d := (load(FrenzyRoll.PATH) as FrenzyRollData).duplicate() as FrenzyRollData
	d.on = true
	FrenzyRoll.override = d


func after_test() -> void:
	FrenzyRoll.override = null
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
		if frame and frame.pilsal_frenzy_line > 0.0:
			assert_float(frame.pilsal_frenzy_line).override_failure_message(sid).is_less(want)
			assert_float(frame.frenzy_at).override_failure_message(sid).is_greater(frame.pilsal_frenzy_line)  # 채움 없는 기본 길
		e.free()
