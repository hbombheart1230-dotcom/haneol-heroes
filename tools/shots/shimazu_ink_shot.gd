extends SceneTree
## 시마즈: 노량 우두머리 구역 바닥에 세워, 먹 그림자 덮어쓰기 있음(ink)·없음(plain)을 같은 자세로 찍는다. _bg는 우두머리 없는 화면.
## godot --path . --resolution 720x1280 -s res://tools/shots/shimazu_ink_shot.gd -- <출력 폴더>


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	await process_frame
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var stage := &"noryang_1598"
	ShotStage.skip_menus(stage)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:
		stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -500)
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(4.0).timeout
	var base := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	for key: String in ["ink", "plain"]:
		var data := base.duplicate() as EnemyData
		if key == "plain":
			for p in ["ink_px_override", "ink_alpha_override", "halo_override", "sat_override"]:
				data.set(p, -1.0)
			data.body_lift = 0.0
		var boss := spawner.spawn_at(data, player.global_position + Vector2(0, -230))
		await create_timer(0.8).timeout
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		boss.sprite.play(&"idle_2")
		boss.sprite.pause()
		boss.sprite.frame = 0
		paused = true
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, key])
		boss.visible = false
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_bg.png" % [out, key])
		print("[ink] %s at=%s draws=%d" % [key, str(boss.get_global_transform_with_canvas().origin),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		paused = false
		boss.queue_free()
		await create_timer(0.5).timeout
	quit()
