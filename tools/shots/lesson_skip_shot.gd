extends SceneTree
## 지난 판의 가르침 패 화면 + '받지 않고 시작' 단추 (1080×2400, 실제 판 위, 순신 2연패 = 두 장 중 첫 화면).
## godot --path . -s res://tools/shots/lesson_skip_shot.gd -- <출력 png>

var out := "user://lesson_skip.png"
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
	GameSettings.lesson_heroes = PackedStringArray([DefeatLesson.key(&"yi_sun_sin", &"hansan_1592", 0) + "=2"])
	GameSettings.save_settings()
	var m: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(m)
	for i in 10:
		await process_frame
	if m.seal_choice and m.seal_choice.cards:
		m.seal_choice.cards._age = 1.0
	print("lesson open %s skip '%s' key %s" % [m.is_choosing(), m.seal_choice.cards.skip_label, m.lesson_key])
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(out)
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.save_settings()
	quit()
