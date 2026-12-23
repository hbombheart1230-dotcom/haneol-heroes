extends SceneTree
## 대장 바로의 패 길 (RushPath) 화면: 전장 고르기의 단추 둘 · 싸움 전 물음 · 직접 고르기 첫 창.
## godot --path . --rendering-driver opengl3 --resolution 720x1280 -s res://tools/shots/rush_path_shot.gd -- <출력 폴더> [영웅 id]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_run(args[0] if args.size() > 0 else "user://", args[1] if args.size() > 1 else "yi_sun_sin")


func _shot(path: String) -> void:
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


func _run(dir: String, hero: String) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = StringName(hero)
	GameSettings.save_settings()
	HitRecordLog.force = true
	var h: HeroData = load("res://data/heroes/%s.tres" % hero)
	var all: Array[HeroData] = [h]
	var real: Array[StageTheme] = []
	for id in h.campaign.ids():
		if ResourceLoader.exists("res://data/stages/%s.tres" % id):
			real.append(load("res://data/stages/%s.tres" % id))
	var sel := StageSelect.new()
	root.add_child(sel)
	await process_frame
	sel.open(h, CampaignProgress.new(real, {}), all)
	sel.press(-5)
	await _shot(dir.path_join("rush_1_list_ask.png"))
	RushPath.picked = RushPath.ways(h)[0]
	await _shot(dir.path_join("rush_2_list_picked.png"))
	sel.free()
	RushPath.picked = &""
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _shot(dir.path_join("rush_3_ask.png"))
	for c in main.get_children():
		if c is CanvasLayer and c.get_child_count() > 0 and c.get_child(0) is RushPathAsk:
			(c.get_child(0) as RushPathAsk).choose(3)
	await _shot(dir.path_join("rush_4_by_hand.png"))
	quit()
