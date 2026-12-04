extends SceneTree
## 진 뒤 판 시작 물음 (LessonAsk: 패를 받으시겠습니까? 받지 않기·1~3장, 1080×2400, 실제 판 위, 순신 3연패).
## godot --path . -s res://tools/shots/lesson_ask_shot.gd -- <출력 png>

var out := "user://lesson_ask.png"
var sv: SubViewport


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	sv = SubViewport.new()
	sv.size = Vector2i(1080, 2400)
	sv.size_2d_override = Vector2i(720, 1600)
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	_run()


func _run() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = false
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.hero_stages = {}
	GameSettings.lesson_heroes = PackedStringArray([DefeatLesson.key(&"yi_sun_sin", &"hansan_1592", 0) + "=3"])
	GameSettings.save_settings()
	var m: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(m)
	for i in 10:
		await process_frame
	if m.lesson_ask:
		m.lesson_ask.step(1.0)
	print("lesson ask open %s max %d key %s" % [m.lesson_ask != null and m.lesson_ask.is_open(), m.lesson_ask.max_n if m.lesson_ask else -1, m.lesson_key])
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(out)
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.save_settings()
	quit()
