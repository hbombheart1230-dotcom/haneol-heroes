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
	var stuck := await d.play_all()
	var casts := []
	var caster: SkillCaster = main.player.get_node("SkillCaster")
	for s in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH]:
		casts.append([s, caster.is_ready(s), snappedf(float(caster.cooldown_left(s)) if caster.has_method("cooldown_left") else -1.0, 0.1)])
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
