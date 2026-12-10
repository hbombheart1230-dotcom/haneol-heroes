extends SceneTree
## 띠 예고 전후: 한산 바닥 위에 졸병 찌르기(170×50)·돌진(460×110)·우두머리 표식 띠를 예고 중(0.6)과 치기 직전 번쩍으로 그린다.
## godot --path . --resolution 720x1280 -s res://tools/shots/band_shot.gd -- <출력 폴더>

var out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	ShotStage.backdrop(self, load("res://data/stages/hansan_1592.tres"), false)
	var n := Node2D.new()
	root.add_child(n)
	n.draw.connect(func() -> void:
		var specs := [[170.0, 50.0, 260.0], [460.0, 110.0, 520.0], [260.0, 100.0, 780.0]]
		for i in 3:
			var l: float = specs[i][0]
			var w: float = specs[i][1]
			var y: float = specs[i][2]
			for col in 2:
				var back := Vector2(40.0 + col * 20.0, y + col * 150.0 if l > 300 else y)
				if l <= 300:
					back = Vector2(60.0 + col * 340.0, y)
				var front := back + Vector2(l, 0)
				TelegraphPaint.band(n, back, front, Vector2(0, w * 0.5), 0.6, col == 1, true, true))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("band.png"))
	print("[band] draw=%d prim=%d" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	quit()
