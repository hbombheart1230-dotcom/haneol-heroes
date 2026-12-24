extends SceneTree
## 처음 받은 사람이 만나는 화면을 차례로 찍는다 (첫 10분, 12-24): 영웅 고르기 → 화면 안내 → 반격·패 안내 → 안내 띠 넷 → 진 결과 → 이긴 뒤 전장 목록.
## godot --path . --resolution 720x1280 -s res://tools/shots/first_ten_shot.gd -- <출력 폴더>
## 옛 판에서도 돌게 새 것(lesson_line 등)은 있을 때만 쓴다. 설정은 따로 된 파일에 쓴다.

var sv: SubViewport
var dir := "user://"


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("[first_ten] ", name)


func _run() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = "user://first_ten_shot.cfg"
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.heroes_all_open = false
	GameSettings.language = "ko"
	GameSettings.save_settings()
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	await _frames(20)
	await _shot("1_hero_select")
	var sel: HeroSelect = main.hero_select
	var c := sel.slot_rect(0).get_center()
	sel.handle_touch(0, c, true)
	sel.handle_touch(0, c, false)
	for i in 300:
		if not sel.is_open():
			break
		await process_frame
	if main.story_intro.is_open():
		main.story_intro.finish()
	await _frames(10)
	if main.stage_select.is_open():  # 옛 판: 전장 목록을 거친다
		await _shot("2_stage_list_first")
		main.stage_select.press(0)
	await _frames(30)
	await _shot("3_coach")
	main.coach_screen.close()
	await _frames(20)
	await _shot("4_walk")
	var run: TutorialProgress = main.tutorial_director.run
	while not run.is_done() and run.current().event != &"skill_counter":
		run.pass_step()
	await _frames(20)
	await _shot("5_counter")
	run.pass_step()
	await _frames(5)
	await _shot("6_upgrade")
	run.skip()
	for i in 240:
		if not main.tutorial_overlay.is_open():
			break
		await process_frame
	var tip := FirstTimeTip.instance
	for id: String in ["dash_empty", "low_hp_thing", "boss_break", "foe_pick"]:
		for t in tip.list.tips:
			if String(t.id) == id:
				tip.current = t
				tip._left = 5.0
				await _shot("7_tip_" + id)
	tip._left = 0.0
	main.player.hit_log.total = 7
	main.player.hit_log.counts[&"attack"] = 5
	main.player.hit_log.final_cause = &"attack"
	main.state.player_died()
	for i in 400:
		if not main.hud.result_hold and not main.state.is_playing():
			break
		await process_frame
	await _frames(20)
	await _shot("8_defeat")
	paused = true
	var list: StageSelect = main.stage_select
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(["hansan_1592"])}
	GameSettings.level_cleared = {"yi_sun_sin/0": PackedStringArray(["hansan_1592"])}
	GameSettings.hero_unlock_pending = "gwanggaeto"
	GameSettings.tips_seen.append("stage_seal")
	list.open(main.player.hero, CampaignProgress.new(main.stages, GameSettings.hero_cleared), HeroUnlock.open_heroes(main.playable_heroes()))
	await _frames(10)
	await _shot("9_list_after_win")
	quit()
