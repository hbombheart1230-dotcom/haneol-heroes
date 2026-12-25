extends SceneTree
## 판 탐침 (메인 12-15): 내보낸 pck 안에서 판에 실제로 들어가 적 생성을 켠 채 돌리고, 전장 사건 하나를 일정 간격으로 억지로 예고시켜
## 실제로 치는지·스크립트 오류가 없는지 본다. load_all_scripts.gd(컴파일만)와 짝 — 이건 판 안에서 돌아가는 길을 본다.
## 쓰기: godot --headless --main-pack <pck> --audio-driver Dummy --script <이 파일의 절대 경로> -- [stage] [hero] [초] [사건 tres 이름 | -] [간격 초]
##   기본: hansan_1592 yi_sun_sin 35 hansan_allied_barrage 5
## 끝 줄: [stage-probe] stage <s> hero <h> seconds <n> event <e> warns <n> strikes <n> enemy_hits <n> script_errors <n> result PASS|FAIL
## 종료코드: 0 = 통과, 1 = 실패 (판이 안 열림·사건 없음·한 번도 안 침·스크립트 오류 1개 이상).
## 시간은 물리 틱(60/초)으로 센다 — 헤드리스는 실제 시계보다 빠르게 돌 수 있어 틱으로 맞춘다.

const TICKS_PER_SECOND := 60


class ErrorCounter extends Logger:
	var script_errors := 0
	var lines := PackedStringArray()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT or code.contains("Parse Error") or rationale.contains("Parse Error") \
				or code.contains("Drawing is only allowed") or rationale.contains("Drawing is only allowed"):  # _draw 밖 그리기는 SCRIPT ERROR가 아니라 엔진 ERROR (12-25)
			script_errors += 1
			if lines.size() < 8:
				lines.append("%s:%d %s %s %s" % [file, line, function, code, rationale])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _counter := ErrorCounter.new()


func _initialize() -> void:
	OS.add_logger(_counter)
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "hansan_1592")
	var hero := StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	var seconds := float(a[2]) if a.size() > 2 else 35.0
	var ev_name: String = a[3] if a.size() > 3 else "hansan_allied_barrage"
	var every := float(a[4]) if a.size() > 4 else 5.0
	var settings_file := OS.get_user_data_dir() + "/stage_probe_%d.cfg" % OS.get_process_id()
	GameSettings.settings_path = settings_file  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	var fail := PackedStringArray()
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate() if packed else null
	if main == null:
		_finish(stage, hero, seconds, ev_name, 0, 0, 0, PackedStringArray(["main 장면 안 열림"]), settings_file)
		return
	root.add_child(main)
	for i in 30:
		await physics_frame
	var player := main.get_node_or_null("Player")
	if player == null:
		fail.append("영웅 없음")
	else:
		player.call("grant_invulnerability", seconds + 60.0)  # 판이 끝나지 않게 (죽으면 다시하기 화면으로 감)
	var ev: Node = null
	if ev_name != "-":
		for n in main.find_children("*", "Node2D", true, false):
			var d: Variant = n.get("data")
			if d is Resource and (d as Resource).resource_path.get_file().get_basename() == ev_name and n.has_method("begin_warn"):
				ev = n
		if ev == null:
			fail.append("사건 없음: " + ev_name)
	var warns := 0
	var next := 0
	var total := int(seconds * TICKS_PER_SECOND)
	for t in total:
		if ev and t >= next:
			ev.call("begin_warn")
			var clock: Object = ev.get("clock")
			clock.set("warn", ev.get("data").get("warn_time"))
			warns += 1
			next += int(every * TICKS_PER_SECOND)
		await physics_frame
	var strikes: int = ev.get("strikes") if ev else 0
	var hits: int = ev.get("enemy_hits_total") if ev else 0
	if ev and strikes == 0:
		fail.append("한 번도 안 침")
	_finish(stage, hero, seconds, ev_name, warns, strikes, hits, fail, settings_file)


func _finish(stage: StringName, hero: StringName, seconds: float, ev_name: String, warns: int, strikes: int, hits: int,
		fail: PackedStringArray, settings_file: String) -> void:
	for l in _counter.lines:
		print("[stage-probe] script error: ", l)
	for f in fail:
		print("[stage-probe] FAIL ", f)
	var ok := fail.is_empty() and _counter.script_errors == 0
	DirAccess.remove_absolute(settings_file)
	print("[stage-probe] stage %s hero %s seconds %d event %s warns %d strikes %d enemy_hits %d script_errors %d result %s"
		% [stage, hero, int(seconds), ev_name, warns, strikes, hits, _counter.script_errors, "PASS" if ok else "FAIL"])
	quit(0 if ok else 1)
