extends SceneTree
## 우두머리 몸·테두리 안 비교: 실제 main의 우두머리 구역 바닥에 같은 자세로 세우고 재질 값만 바꿔 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_look_variants.gd -- <출력 폴더>

const BOSSES := [["four_garrisons_1443", "four_garrisons_chief"], ["yodong_402", "yodong_murongxi"], ["silla_relief_400", "silla_relief_chief"],
	["tsushima_1419", "tsushima_pirate_chief"], ["chochungdo", "cc_frog"]]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	for pair: Array in BOSSES:
		var stage := StringName(pair[0])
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
		var data := load("res://data/enemies/%s.tres" % pair[1]) as EnemyData
		var boss := spawner.spawn_at(data, player.global_position + Vector2(0, -230))
		await create_timer(1.0).timeout
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		boss.global_position = player.global_position + Vector2(0, -160)
		player.visible = false
		boss.sprite.set("animation", &"run_2")
		boss.sprite.set("frame", 1)
		boss.reset_physics_interpolation()
		(player.get_node("Camera2D") as Camera2D).reset_smoothing()
		for i in 3:
			await process_frame
		print("[five] screen %s" % str(boss.get_global_transform_with_canvas().origin))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, pair[1]])
		print("[five] %s" % pair[1])
		main.queue_free()
		await create_timer(0.6).timeout
	quit()
