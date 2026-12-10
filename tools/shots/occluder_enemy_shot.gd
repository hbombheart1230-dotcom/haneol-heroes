extends SceneTree
## 앞 가림 전후 (12-08 메인): 영웅을 지도 큰 소품 뒤에 세워 가림을 켜고, 그 소품 칸 안(영웅 옆)에 우두머리를 세운다.
## 고치기 전에는 소품 칸 전체가 덧그려져 우두머리 다리가 반투명 소품에 덮였다.
## godot --path . --resolution 720x1280 -s res://tools/shots/occluder_enemy_shot.gd -- <무대 id> <출력 png>
## 결과 줄: OCCLUDER <무대> box <칸> shown <n> draws <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(a[0]), &"yi_sun_sin")
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.set_physics_process(false)
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	player.set_physics_process(false)
	var occ: PropOccluders = main.get_node("Arena").occluders
	var best := -1
	for i in occ._boxes.size():  # 가장 넓은 칸
		if best < 0 or occ._boxes[i].get_area() > occ._boxes[best].get_area():
			best = i
	var box: Rect2 = occ._boxes[best]
	var base: float = occ._bases[best]
	var foot := Vector2(box.position.x + box.size.x * 0.3, base - 20.0)
	player.global_position = foot
	var boss_data: EnemyData = main.run_config.stage.boss
	var boss := spawner.spawn_at(boss_data, Vector2(box.position.x + box.size.x * 0.72, base - 10.0))
	boss.set_physics_process(false)
	var cam := main.get_viewport().get_camera_2d()
	if cam:
		cam.global_position = Vector2(box.get_center().x, base - 120.0)
	for i in 50:
		player.global_position = foot
		await process_frame
	await RenderingServer.frame_post_draw
	print("OCCLUDER %s box %s shown %d draws %d" % [a[0], box, occ.shown_count(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	root.get_texture().get_image().save_png(a[1])
	quit()
