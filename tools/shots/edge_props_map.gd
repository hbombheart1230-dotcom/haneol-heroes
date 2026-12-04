extends SceneTree
## 수박밭(초충도 1구역) 전체를 한 장에: 막는 원(빨강)·난간 자리(파랑)·흩뿌린 소품 칸(초록)을 겹쳐 찍고 목록을 찍는다 (가장자리·큰 소품 시안, 2026-12-03).
## godot --path . -s res://tools/shots/edge_props_map.gd -- <출력 png> [overlay 0/1]

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.hero_picked = true
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"chochungdo"
	GameSettings.hero_id = &"shin_saimdang"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner")
	spawner.set_process(false)
	spawner.set_physics_process(false)
	var arena := main.get_node("Arena") as Arena
	var player := main.get_node("Player") as Node2D
	player.global_position = Vector2(869, -32)
	var cam := player.get_node("Camera2D") as Camera2D
	cam.limit_left = -100000
	cam.limit_top = -100000
	cam.limit_right = 100000
	cam.limit_bottom = 100000
	cam.position_smoothing_enabled = false
	cam.global_position = Vector2(0, 0)
	cam.top_level = true
	cam.zoom = Vector2.ONE * 0.44
	for it in arena.props.items:
		if it[1] == 2:
			var tex: Texture2D = arena.theme.prop_textures[it[3]]
			print("[prop] ", tex.resource_path.get_file(), " at ", it[0], " scale ", it[2], " size ", tex.get_size() * float(it[2]))
	for c in arena.obstacles.circles:
		print("[circle] ", c)
	if args.size() < 2 or args[1] != "0":
		var ov := Overlay.new()
		ov.arena = arena
		ov.z_index = 200
		main.add_child(ov)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	quit()


class Overlay extends Node2D:
	var arena: Arena

	func _draw() -> void:
		for c in arena.obstacles.circles:
			draw_arc(Vector2(c.x, c.y), c.z, 0, TAU, 48, Color(1, 0, 0), 4.0)
		for it in arena.props.items:
			if it[1] == 2:
				var tex: Texture2D = arena.theme.prop_textures[it[3]]
				draw_rect(StageProps.picture_rect(it[0], tex.get_size() * float(it[2])), Color(0, 0.7, 0), false, 3.0)
		for e in [Vector2(872, 1143), Vector2(872, 724), Vector2(869, -32)]:
			draw_circle(e, 14, Color(0, 0.3, 1))
		draw_rect(Rect2(-870, -1370, 1740, 2740), Color(0, 0.6, 1), false, 3.0)
