extends "res://tools/shots/hunt_travel.gd"
## 곁 모드 길을 진짜 화면에서 손가락으로 (메인 12-23): 전장 목록 → 곁 모드 단추 → 패 → 판 → 쓰러짐 → 다시 하기 → 쓰러짐 → 전장 목록 → 보통 전장.
## HH_WALK_MODE = hunt | endless, HH_AP_HERO. → <출력>/walk_*.png, [walk] 줄 (맞지 않으면 끝값 1).


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var mode := StringName(OS.get_environment("HH_WALK_MODE"))
	var hero := OS.get_environment("HH_AP_HERO") if OS.get_environment("HH_AP_HERO") != "" else "yi_sun_sin"
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	_stage = String(h.campaign.slots[0].id)
	_settings("res://data/heroes/%s.tres" % hero)
	GameSettings.want_stage_list = true
	GameSettings.save_settings()
	RunRecords.recording = true
	change_scene_to_packed(load(MAIN))
	await _until(func() -> bool: return current_scene != null and current_scene.get("stage_select") != null and current_scene.stage_select.visible, 300)
	var sel: StageSelect = current_scene.stage_select
	await _shot("walk_1_list", 10)
	await _tap(StageSelectTabs.rect(sel._vp(), 1).get_center())
	await _shot("walk_2_side", 20)
	_check("무한 갈래의 패가 보인다", StageSelectSide.shown(sel))
	var at := -1
	var list := SideMode.shown()
	for i in list.size():
		if list[i].id == mode:
			at = i
	_check("%s 단추가 있다" % mode, at >= 0)
	await _tap(StageSelectSide.rect_of(sel._vp(), at).get_center())  # 고르는 창 없이 바로 시작
	await _wait(30)
	await _playing(mode, "판이 열린다")
	await _shot("walk_3_run", 60)
	await _fall(true)  # 진짜로 맞아서: 까닭 줄이 있는 결과 화면
	await _shot("walk_4_result", 20)
	_check("결과 값이 있다 %s" % str(current_scene.hud.side_result.get("values", {})), not current_scene.hud.side_result.is_empty())
	var id := current_scene.get_instance_id()
	await _tap(ResultDrawer.replay_rect(root.get_visible_rect().size).get_center())
	await _until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != id, 300)
	await _wait(20)
	await _playing(mode, "다시 하기 = 같은 모드")
	_check("처음부터 (경지 1, 0초대)", current_scene.progress.level == 1 and current_scene.state.elapsed < 5.0)
	await _fall()
	id = current_scene.get_instance_id()
	await _tap(ResultDrawer.list_rect(root.get_visible_rect().size).get_center())
	await _until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != id and current_scene.get("stage_select") != null and current_scene.stage_select.visible, 300)
	_check("전장 목록으로", current_scene.stage_select.visible and String(SideMode.of(current_scene)) == "")
	await _shot("walk_5_back", 10)
	sel = current_scene.stage_select
	_check("보던 갈래(무한)로 돌아온다", StageSelectSide.shown(sel))
	await _tap(StageSelectTabs.rect(sel._vp(), 0).get_center())
	await _tap(sel.card_rect(0).get_center())
	await _wait(60)
	var m := current_scene
	_check("보통 전장은 보통 판 (모드 '%s', 물결 %d, 패 가림 없음 %s)" % [SideMode.of(m), m.spawner.waves.data.waves.size() if m.spawner.waves else 0, CardFree.on],
		not m.waiting_pick and String(SideMode.of(m)) == "" and not CardFree.on and m.spawner.waves.data.waves.size() == 6)
	await _shot("walk_6_plain", 30)
	print("[walk] %s %s bad %d" % [mode, hero, _bad])
	SideMode.stop()
	FoeHunt.stop()
	BossSim.reset_globals()
	quit(1 if _bad > 0 else 0)


func _playing(mode: StringName, what: String) -> void:
	var m := current_scene
	_check("%s (%s, 전장 %s)" % [what, SideMode.of(m), m.run_config.stage.id if m.run_config.stage else &"-"],
		SideMode.of(m) == mode and m.state.is_playing() and not m.waiting_pick and not paused)


func _fall(by_enemy: bool = false) -> void:
	var m := current_scene
	m.player.health.current = 1
	if not by_enemy:
		m.player.health.damage(9999)
	await _until(func() -> bool:
		if by_enemy and m.is_choosing():
			_pick(m)
		return not m.state.is_playing() and not m.hud.result_hold and paused, 3600)
	for i in 60:  # 결과 화면이 누름을 받기까지 (restart_delay)
		await process_frame


func _tap(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = pos
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(4)
