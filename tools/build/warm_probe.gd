extends SceneTree
## 예열 탐침 (메인 12-28): 같은 영웅·전장을 두 번 시작해 둘째 판에서 TextWarmCache.hits가 느는지(글 목록을 저장본에서 읽음),
## 숨은 예열 화면의 배율이 본 화면과 같은지 본다. 쓰기: godot --headless --main-pack <pck> --script <이 파일> -- [stage] [hero]
## 끝 줄: [warm-probe] hits_first <n> hits_second <n> screens <n> main_scale <f> warm_scale <f> result PASS|FAIL


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var settings_file := OS.get_user_data_dir() + "/warm_probe_%d.cfg" % OS.get_process_id()
	GameSettings.settings_path = settings_file
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[0] if a.size() > 0 else "hansan_1592")
	GameSettings.hero_id = StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	GameSettings.hero_picked = true
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	TextWarmCache.dir = "user://warm_probe_%d" % OS.get_process_id()  # 사용자 저장본을 안 건드리고 첫 판은 꼭 센다
	var hits: Array[int] = []
	var screens := 0
	var main_scale := root.get_oversampling()
	var warm_scale := -1.0
	var same := true
	for run in 2:
		var before := TextWarmCache.hits
		var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(main)
		var seen := {}
		for t in 90:
			await physics_frame
			for sv: SubViewport in main.find_children("*", "SubViewport", true, false):
				if not seen.has(sv) and sv.get_child_count() > 0 and sv.get_child(0) is FxWarmupLayer:
					seen[sv] = true
					screens += 1
					main_scale = root.get_oversampling()
					warm_scale = sv.oversampling_override
					same = same and is_equal_approx(main_scale, warm_scale)
		hits.append(TextWarmCache.hits - before)
		main.queue_free()
		for i in 10:
			await process_frame
	for f in DirAccess.get_files_at(TextWarmCache.dir):
		DirAccess.remove_absolute(TextWarmCache.dir.path_join(f))
	DirAccess.remove_absolute(TextWarmCache.dir)
	DirAccess.remove_absolute(settings_file)
	var ok := hits[0] == 0 and hits[1] > 0 and screens >= 2 and same
	print("[warm-probe] hits_first %d hits_second %d screens %d main_scale %.3f warm_scale %.3f result %s" % [
		hits[0], hits[1], screens, main_scale, warm_scale, "PASS" if ok else "FAIL"])
	quit(0 if ok else 1)
