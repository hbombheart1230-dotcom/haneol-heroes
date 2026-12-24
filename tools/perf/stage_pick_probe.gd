extends SceneTree
## 전장을 뒤에서 읽는 길(StageShelf)을 실제 창에서 끝까지: 앱 켜기(boot) → 본 장면 → 전장 목록 → 고르기 → 판, 목록으로 → 다른 전장.
## 시험(headless)은 뒤에서 읽지 않으므로 이 길은 여기서만 돈다. 가장 긴 틀(ms)도 적는다 (소프트웨어 그리기라 견주기만).
##   capture.yml -f script=res://tools/perf/stage_pick_probe.gd -f args='{OUT}/x'
## 끝 줄 [pick] PASS | FAIL

var _fail := PackedStringArray()


func _initialize() -> void:
	_run()


func _run() -> void:
	GameSettings.settings_path = "user://pick_probe_%d.cfg" % OS.get_process_id()
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.coach_seen = true
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.language = "ko"
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(["hansan_1592", "myeongnyang_1597"])}
	GameSettings.save_settings()
	var boot: Node = (load("res://scenes/boot.tscn") as PackedScene).instantiate()
	await process_frame  # 나무가 돌기 시작한 뒤에 붙인다
	root.add_child(boot)  # boot는 도구가 첫 장면으로 띄우면 아무것도 안 하므로 (_ready), 붙인 다음에 지금 장면으로
	current_scene = boot
	var m: Node = await _main_after(null)
	_check(m != null, "본 장면이 안 뜸")
	if m == null:
		quit(1)
		return
	_check(not root.has_meta(StageShelf.BOOT_META), "미리 읽은 전장을 안 받음")
	_check(m.run_config.stage != null and m.run_config.stage.id == &"hansan_1592", "깔린 전장이 다름")
	m.title_screen.entered.emit()
	for i in 5:
		await process_frame
	_check(m.stage_select.is_open(), "전장 목록이 안 열림")
	await _pick(m, 0, &"hansan_1592")
	GameSettings.back_to_stage_list()
	m.restart()
	m = await _main_after(m)
	_check(m.stage_select.is_open(), "돌아온 목록이 안 열림")
	await _pick(m, 1, &"myeongnyang_1597")  # 미리 읽은 것(노량)이 아닌 전장을 바로 고른다
	_check(not StageShelf.busy(), "읽던 것이 남음")
	m.restart()  # 다시 하기: 같은 전장
	m = await _main_after(m)
	print("[pick] %s %s" % ["PASS" if _fail.is_empty() else "FAIL", ", ".join(_fail)])
	GameSettings.remove_save_files()
	quit(0 if _fail.is_empty() else 1)


func _pick(m: Node, slot: int, want: StringName) -> void:
	var t0 := Time.get_ticks_msec()
	m.stage_select.hide()
	m.stage_select.stage_picked.emit(m.player.hero.campaign.slots[slot].id)
	var shown: bool = m.stage_select.visible
	var frames := 0
	var longest := 0
	while m.waiting_pick and frames < 3000:
		var a := Time.get_ticks_msec()
		await process_frame
		longest = maxi(longest, Time.get_ticks_msec() - a)
		frames += 1
		if m.waiting_pick and StageWait.on(m):
			BackKey.press(m)  # 읽는 동안은 설정이 열리지 않아야 한다
			_check(not m.settings.is_open(), "%s 읽는 동안 설정이 열림" % want)
			if frames == 3 and not OS.get_cmdline_user_args().is_empty():
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s_%s.png" % [OS.get_cmdline_user_args()[0], want])
	print("[pick] %s: %d ms, 틀 %d, 가장 긴 틀 %d ms, 기다리는 동안 목록 보임 %s" % [want, Time.get_ticks_msec() - t0, frames, longest, shown])
	_check(not m.waiting_pick, "%s 판이 안 열림" % want)
	_check(m.run_config.stage.id == want, "%s 대신 %s" % [want, m.run_config.stage.id])
	_check(not m.stage_select.visible, "%s 목록이 안 닫힘" % want)
	_check(not m.run_config.stage is StageCard and m.run_config.stage.boss.patterns.size() + int(m.run_config.stage.boss.attack != null) > 0, "%s 이름표로 판을 엶" % want)
	for i in 20:
		await process_frame


func _main_after(old: Node) -> Node:
	var t0 := Time.get_ticks_msec()
	for i in 6000:
		await process_frame
		if i % 300 == 299 and old == null and is_instance_valid(current_scene) and "main_scene" in current_scene:
			print("[pick] boot %d ms: 본 장면 %d, 전장 '%s' %d, 영상 끝 %s" % [Time.get_ticks_msec() - t0, ResourceLoader.load_threaded_get_status(current_scene.main_scene), current_scene._stage_path,
				ResourceLoader.load_threaded_get_status(current_scene._stage_path) if current_scene._stage_path != "" else -1, current_scene._video_done])
		if current_scene and current_scene != old and is_instance_valid(current_scene) and "run_config" in current_scene and current_scene.is_node_ready():
			return current_scene
	return null


func _check(ok: bool, why: String) -> void:
	if not ok:
		_fail.append(why)
		print("[pick] 어긋남: ", why)
