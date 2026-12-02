extends GdUnitTestSuite
## 탐침 (한 번 쓰고 버림): 느린 PC를 흉내 내 (프레임마다 OS.delay_msec) 사임당·순신 첫 판 안내를 돌려 어디서 막히는지 진단 줄을 남긴다.


class Slow extends Node:
	var ms := 0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_d: float) -> void:
		if ms > 0:
			OS.delay_msec(ms)


func _main(hero: StringName) -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = hero
	GameSettings.hero_stages = {}
	GameSettings.stage_picked = false
	GameSettings.tutorial_enabled = true
	GameSettings.want_stage_list = false
	GameSettings.tutorial_done = false
	GameSettings.coach_seen = true
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.skill_button_enabled = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


func _probe(hero: String, ms: int) -> void:
	var slow: Slow = auto_free(Slow.new())
	slow.ms = ms
	add_child(slow)
	var main := _main(StringName(hero))
	await get_tree().process_frame
	await get_tree().physics_frame
	var d := TutorialDriver.new(self, main)
	var sc: SkillCaster = main.player.get_node("SkillCaster")
	var run: TutorialProgress = main.tutorial_director.run
	var t0 := Time.get_ticks_msec()
	var ev := func(what: String) -> void:
		var step := run.current()
		print("[tut-ev] %s ms=%d t=%.2f %s step=%s dashing=%s ready=%s,%s dist=%.0f" % [hero, ms, (Time.get_ticks_msec() - t0) / 1000.0, what,
			step.event if step else &"-", main.player.is_dashing(), sc.is_ready(SkillCaster.Slot.TAP), sc.is_ready(SkillCaster.Slot.DASH),
			main.player.global_position.distance_to(main.tutorial_director.sparring.enemy.global_position) if main.tutorial_director.sparring.enemy and is_instance_valid(main.tutorial_director.sparring.enemy) else -1.0])
	sc.skill_started.connect(func(slot: int, d: SkillDef) -> void: ev.call("started %d %s burst=%s dur=%s lv=%d runs=%s" % [slot, d.get_script().resource_path.get_file(), str(d.get("burst_damage")), str(d.get("duration")), d.vfx_level, str(main.build.picked if "picked" in main.build else [])]))
	sc.skill_cast.connect(func(slot: int, _h: int) -> void: ev.call("cast %d" % slot))
	run.advanced.connect(func(i: int) -> void: ev.call("advanced %d" % i))
	main.player.dash_started.connect(func(_v: Vector2) -> void: ev.call("dash_start"))
	main.player.evaded.connect(func() -> void: ev.call("EVADED open=%s left=%.2f" % [sc.is_counter_open(), sc._counter_left]))
	var was := [false]
	var watch := func() -> void:
		var o: bool = sc.is_counter_open()
		var st := run.current()
		if o != was[0] and st and st.event == &"skill_counter":
			ev.call("counter_open=%s left=%.2f" % [o, sc._counter_left])
		was[0] = o
	get_tree().physics_frame.connect(watch)
	var stuck := await d.play_all()
	var casts := []
	var caster: SkillCaster = main.player.get_node("SkillCaster")
	for s in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH]:
		casts.append([s, caster.is_ready(s), snappedf(float(caster.cooldown_left(s)) if caster.has_method("cooldown_left") else -1.0, 0.1)])
	get_tree().physics_frame.disconnect(watch)
	print("[tut-probe] %s ms=%d stuck='%s' log=%s skills=%s diag=%s" % [hero, ms, stuck, d.log, casts, d.diagnose()])
	if main.tutorial_director and main.tutorial_director.run:
		main.tutorial_director.run.skip()
	get_tree().paused = false
	main.queue_free()
	GameSettings.tutorial_done = true
	GameSettings.skill_button_enabled = false
	GameSettings.save_settings()
	await get_tree().process_frame


func test_shin_saimdang_0(timeout := 280000) -> void:
	await _probe("shin_saimdang", 0)




func test_shin_saimdang_80(timeout := 280000) -> void:
	await _probe("shin_saimdang", 80)


func test_shin_saimdang_160(timeout := 280000) -> void:
	await _probe("shin_saimdang", 160)


func test_shin_saimdang_260(timeout := 280000) -> void:
	await _probe("shin_saimdang", 260)


func test_yi_sun_sin_160(timeout := 280000) -> void:
	await _probe("yi_sun_sin", 160)


func test_yi_sun_sin_260(timeout := 280000) -> void:
	await _probe("yi_sun_sin", 260)
