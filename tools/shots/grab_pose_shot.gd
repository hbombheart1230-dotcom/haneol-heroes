extends SceneTree
## 갈다합이 영웅을 들 자세 고르기 (29): 동작·시각마다 몸과 오른손 자리. 한 장 = 한 줄에 여덟 칸 (오른쪽을 봄 · 왼쪽을 봄).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/grab_pose_shot.gd -- <out>


func _initialize() -> void:
	create_timer(240.0, true, false, true).timeout.connect(quit)
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(720, 1280)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for i in 240:
		p.health.current = p.health.max
		await process_frame
	sp.active = false
	e.set_physics_process(false)
	e.global_position = p.global_position + Vector2(0, 40)
	p.global_position += Vector2(0, -900)
	var cam := root.get_camera_2d()
	var rig := EnemySprite3D.rig_of(e)
	var legs := LassoLegs.new(e)
	for key: String in ["l1_attack", "attack", "attack2", "l1_attack2"]:
		var sheet := Image.create(8 * 260, 300, false, Image.FORMAT_RGB8)
		for i in 8:
			var t := lerpf(0.05, 1.55, (i % 4) / 3.0)
			var face := Vector2(1, 0.4) if i < 4 else Vector2(-1, 0.4)
			for n in 40:
				rig.set_facing(face, 1.0 / 60.0)
				rig.play_body(key, false, t, 0.0)
				if cam:
					cam.global_position = e.global_position
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var at := root.get_canvas_transform() * e.global_position
			var hand := legs.hand() - e.global_position
			print("POSE %s %.2f 얼굴 %+d 손 %s 화면 %s" % [key, t, int(face.x), hand.round(), at.round()])
			var r := Rect2i(Vector2i(at) - Vector2i(260, 470), Vector2i(520, 600)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			var c := img.get_region(r)
			c.resize(260, 300)
			c.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(c, Rect2i(0, 0, 260, 300), Vector2i(i * 260, 0))
		sheet.save_png(out + "/pose_%s.png" % key)
	quit()
