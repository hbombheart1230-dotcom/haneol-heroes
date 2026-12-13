extends SceneTree
## 두 우두머리를 같은 전장·같은 조명(그 전장 우두머리 구역)에 나란히 세워 찍는다 (공격 끔).
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_pair_shot.gd -- <출력 폴더> <전장 id> <적 id 왼쪽> <적 id 오른쪽>
## 예: ... -- build/pair noryang_1598 noryang_shimazu myeongnyang_kurushima (12-13 시마즈 원래 색 vs 구루시마)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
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
	var cam := root.get_viewport().get_camera_2d()
	var center: Vector2 = cam.get_screen_center_position() if cam else player.global_position
	player.global_position = center + Vector2(0, 380)  # 우두머리가 영웅(아래)을 보고 앞면이 보이게
	var bosses: Array[Enemy] = []
	for i in 2:
		var data := load("res://data/enemies/%s.tres" % a[2 + i]) as EnemyData
		bosses.append(spawner.spawn_at(data, center + Vector2(-170 + 340 * i, -20)))
	await create_timer(1.5).timeout
	for i in 2:  # 들어오는 연출로 움직였으면 제자리로 (공격 끔)
		bosses[i].process_mode = Node.PROCESS_MODE_DISABLED
		bosses[i].global_position = center + Vector2(-170 + 340 * i, -20)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/%s_%s_%s.png" % [out, a[1], a[2], a[3]]
	root.get_texture().get_image().save_png(path)
	print("[pair] ", path, " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
