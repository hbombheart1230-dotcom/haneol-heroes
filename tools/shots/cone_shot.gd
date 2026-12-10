extends SceneTree
## 부채 예고 전후: 한산 바닥 위에 부채(100°·110°·140°·온 바퀴)를 예고 중(0.6)과 치기 직전 번쩍으로 그린다.
## godot --path . --resolution 720x1280 -s res://tools/shots/cone_shot.gd -- <출력 폴더>


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	ShotStage.backdrop(self, load("res://data/stages/hansan_1592.tres"), false)
	var n := Node2D.new()
	root.add_child(n)
	n.draw.connect(func() -> void:
		var specs := [[100.0, 190.0, 220.0], [110.0, 160.0, 500.0], [140.0, 170.0, 780.0], [360.0, 130.0, 1080.0]]
		for i in specs.size():
			var half := deg_to_rad(specs[i][0] * 0.5)
			for col in 2:
				var at := Vector2(90.0 + col * 360.0 if specs[i][0] < 300.0 else 180.0 + col * 360.0, specs[i][2])
				TelegraphPaint.cone(n, at, 0.0, half, specs[i][1], 0.6, col == 1, true, true))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("cone.png"))
	print("[cone] draw=%d prim=%d" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	quit()
