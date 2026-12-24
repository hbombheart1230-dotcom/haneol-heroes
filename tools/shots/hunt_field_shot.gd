extends SceneTree
## 적장 사냥 촬영 (사용자 12-24 "적장들만, 공통 맵"): 진짜 게임에서 전장 고르기 → 적장 사냥 → 벌판의 정예 칸.
## 영웅은 맞지 않게 해 두고 3초·7초에 찍는다. 판에 있는 적 id를 적는다 (졸병이 없어야 한다).
## godot --path . --rendering-driver opengl3 --resolution 720x1280 -s res://tools/shots/hunt_field_shot.gd -- <출력 폴더> [영웅 id]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "user://"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(args[1] if args.size() > 1 else "yi_sun_sin")
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	SideMode.data(SideMode.HUNT).ready = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for k in 120:
		await process_frame
	var sel: StageSelect = main.stage_select
	StageSelectSide.last = 1
	sel.press(StageSelectSide.WHAT)
	for k in 10:
		await process_frame
	var panel := StageSelectSide.panel(sel)
	var at := -1
	for i in panel.modes.size():
		if panel.modes[i].id == SideMode.HUNT:
			at = i
	panel.pick(at)
	var t := 0.0
	var shots := {0.8: "hunt_field_title.png", 3.0: "hunt_field_03s.png", 7.0: "hunt_field_07s.png"}
	while not shots.is_empty() and t < 60.0:
		await process_frame
		main = current_scene if current_scene else main
		var p := main.get_node_or_null("Player") as Player
		if p == null:
			continue
		p.grant_invulnerability(9999.0)
		if main.is_choosing():
			main.seal_choice.pick(0)
		t += root.get_process_delta_time()
		for at_sec: float in shots.keys():
			if t >= at_sec:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(dir.path_join(shots[at_sec]))
				var ids := PackedStringArray()
				var grunts := 0
				for e: Enemy in main.get_tree().get_nodes_in_group(Enemy.GROUP):
					ids.append(String(e.data.id))
					grunts += 1 if FoeHuntOnly.grunt(e.data) else 0
				var st: StageTheme = main.run_config.stage if main.get("run_config") else null
				print("[hunt-shot] %.1fs mode %s stage %s walk %d zones %d foes %s grunts %d draws %d" % [t, SideMode.of(main), st.id if st else &"?",
					st.walk_area.size() if st else -1, st.zones.size() if st else -1, ",".join(ids), grunts,
					int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
				shots.erase(at_sec)
	quit()
