extends SceneTree
## 전장 고르기 난이도 단추 캡처: 보통 → 어려움 → 지옥 (눌러 바꾼 뒤), 한 크기.
## godot --path . -s res://tools/shots/difficulty_pick_shot.gd -- <출력 폴더> <이름> <가로> <세로>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0]
	var vp := Vector2(float(a[2]), float(a[3]))
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.difficulty_id = &"normal"
	var sv := SubViewport.new()
	sv.size = Vector2i(vp)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var screen := StageSelect.new()
	screen.size = vp
	sv.add_child(screen)
	await process_frame
	var real: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		real.append(load("res://data/stages/%s.tres" % id))
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	var yi: HeroData = all[0]
	screen.open(yi, CampaignProgress.new(real, {"yi_sun_sin": PackedStringArray(["hansan_1592"])}), all)
	for lv in ["normal", "hard", "hell"]:
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(dir.path_join("difficulty_%s_%s.png" % [a[1], lv]))
		DifficultyPick.press()
	GameSettings.difficulty_id = &"normal"
	quit()
