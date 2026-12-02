extends SceneTree
## 판을 여러 번 하면 메모리가 쌓이는지 (2026-12-02 메인: 한산 시뮬 판당 ~1.3GB → 폰에서 몇 판 뒤 튕김 의심).
## 진짜 main.tscn: 전장 목록 → 판 시작 → 우두머리 부름 → 짐 → 결과 화면 → 전장 나가기 → 전장 목록, CYCLES번.
## 고리마다 "[run-mem]" 줄 (정적 메모리·물체·자원·노드·떠돌이 노드 수). test_run_cycle_mem.gd가 따로 띄운 Godot에서 돌린다.
## godot --headless --path . -s res://tests/run_cycle_mem_drive.gd

const CYCLES := 6

var _fails := 0


func _initialize() -> void:
	# 지킴이: 기다림에 걸려 멈추면 스스로 끝낸다 (부르는 쪽 OS.execute는 막혀서 시험 시간 제한이 못 끊는다, 검토 지적).
	create_timer(300.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog 300s")
		quit(2))
	_run()


func _say(ok: bool, what: String) -> void:
	print(("STEP ok " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _tap(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = root.get_final_transform() * p
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _wait(2)


func _mem(tag: String) -> void:
	print("[run-mem] %s: static %.0f MB, objects %d, resources %d, nodes %d, orphans %d" % [tag,
		OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])


func _cycle(i: int) -> void:
	var m := current_scene
	GameSettings.lesson_heroes = PackedStringArray()  # 앞 고리에서 진 판의 '지난 판의 가르침' 패가 판을 멈추지 않게 (메모리만 잰다)
	await _tap(m.stage_select.card_rect(0).get_center())
	await _wait(120)
	_say(not m.waiting_pick, "고리 %d: 판 시작" % i)
	m.spawner.spawn_boss()
	await _wait(240)
	m.state.player_died()
	await _wait(30)
	var id0 := m.get_instance_id()
	var gear: SettingsButton = m.find_child("SettingsButton", true, false)
	await _tap(gear.center())
	await _tap(m.settings.exit_rect().get_center())
	await _tap(m.settings.confirm_yes_rect().get_center())
	await _wait(30)
	var n := current_scene
	_say(n != null and n.get_instance_id() != id0 and n.stage_select.is_open(), "고리 %d: 전장 목록으로" % i)
	_mem("cycle %d" % i)


func _run() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = StringName(OS.get_environment("HH_MEM_HERO")) if OS.get_environment("HH_MEM_HERO") != "" else &"yi_sun_sin"
	GameSettings.want_stage_list = true
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.coach_seen = true
	GameSettings.save_settings()
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(10)
	_mem("start")
	for i in CYCLES:
		await _cycle(i + 1)
	print("DRIVE DONE fails=%d" % _fails)
	quit(1 if _fails > 0 else 0)
