extends GdUnitTestSuite
## 탐침 (흔들림 확인용, 통합에 안 넣음): 첫 판 안내를 영웅마다 느린 PC 흉내(프레임마다 OS.delay_msec 0~260)로 다섯 번씩, 모두 20번.

const DELAYS := [0, 60, 120, 180, 260]


class Slow extends Node:
	var ms := 0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_d: float) -> void:
		if ms > 0:
			OS.delay_msec(ms)


func _once(hero: StringName, ms: int) -> String:
	var slow: Slow = Slow.new()
	slow.ms = ms
	add_child(slow)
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
	await get_tree().process_frame
	await get_tree().physics_frame
	var d := TutorialDriver.new(self, main)
	var stuck := await d.play_all()
	print("[tut-repeat] %s ms=%d stuck='%s' log=%s" % [hero, ms, stuck, d.log])
	if main.tutorial_director and main.tutorial_director.run:
		main.tutorial_director.run.skip()
	get_tree().paused = false
	main.queue_free()
	slow.queue_free()
	GameSettings.tutorial_done = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.skill_button_enabled = false
	GameSettings.hero_clears = {}
	GameSettings.save_settings()
	await get_tree().process_frame
	return String(stuck)


func _five(hero: StringName) -> void:
	var bad: Array = []
	for ms in DELAYS:
		var s := await _once(hero, ms)
		if s != "":
			bad.append("%dms:%s" % [ms, s])
	assert_array(bad).override_failure_message("%s stuck %s" % [hero, bad]).is_empty()


func test_yi_sun_sin(timeout := 1800000) -> void:
	await _five(&"yi_sun_sin")


func test_gwanggaeto(timeout := 1800000) -> void:
	await _five(&"gwanggaeto")


func test_sejong(timeout := 1800000) -> void:
	await _five(&"sejong")


func test_shin_saimdang(timeout := 1800000) -> void:
	await _five(&"shin_saimdang")
