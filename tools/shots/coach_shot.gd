extends SceneTree
## 화면 안내(처음 한 번, CoachScreen)가 열린 실제 판을 찍는다 (이순신, 한산).
## godot --path . --resolution 720x1280 -s res://tools/shots/coach_shot.gd -- <출력.png> [높이] [button=기술 단추 켬]
## 설정은 따로 된 파일에 써서 실제 설정을 건드리지 않는다.


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var height := int(a[1]) if a.size() > 1 else 1600
	var button := a.size() > 2 and a[2] == "button"
	GameSettings.settings_path = "user://coach_shot_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = false
	GameSettings.skill_button_enabled = button
	GameSettings.save_settings()
	var sv := SubViewport.new()
	sv.size = Vector2i(720, height)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(a[0])
	print("[coach_shot] open=%s" % main.coach_screen.is_open())
	quit()
