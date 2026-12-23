extends SceneTree
## 적장 몸마다 맞은 기울기 (Live3DBodyBend.set_lean): 서기 · 왼쪽 · 오른쪽 · 내려침을 한 줄씩 (12-23, 뼈로 되는 몸인지 눈으로).
## godot --path . --rendering-driver opengl3 -s res://tools/live3d/hit_lean_board.gd -- <출력 폴더> [도=15] <live3d id>...

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const CELL := 150
const COLS := 4


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var deg := float(a[1])
	var ids := a.slice(2)
	var bg := ColorRect.new()
	bg.color = Color(0.62, 0.58, 0.5)
	bg.size = Vector2(CELL * 4, CELL)
	root.add_child(bg)
	var per := 10
	var page := 0
	while page * per * COLS < ids.size():
		var img := Image.create(CELL * 4 * COLS, CELL * per, false, Image.FORMAT_RGBA8)
		for i in per * COLS:
			var n := page * per * COLS + i
			if n >= ids.size():
				break
			var d := load("res://data/live3d/%s.tres" % ids[n]) as Live3DHeroData
			var r: Node = Rig.new()
			root.add_child(r)
			r.setup(d, {})
			var spr := Sprite2D.new()
			spr.texture = r.texture()
			spr.scale = Vector2.ONE * float(CELL) / r.texture().get_width()
			root.add_child(spr)
			r.set_facing(Vector2(0.0, 1.0), 10.0)
			for k in 4:
				spr.position = Vector2(CELL * (k + 0.5), CELL * 0.5)
				r.play_body("idle", true, 0.0, 0.0)
				var v: Vector2 = [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.ZERO][k] * deg_to_rad(deg)
				r.set_lean(v, deg_to_rad(deg) * 1.4 if k == 3 else 0.0, 0.7, 0.6)
				for w in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var shot := root.get_texture().get_image()
				shot.convert(Image.FORMAT_RGBA8)
				img.blit_rect(shot, Rect2i(CELL * k, 0, CELL, CELL), Vector2i((i % COLS) * CELL * 4 + k * CELL, (i / COLS) * CELL))
			print("BOARD page %d row %d col %d %s can_lean %s" % [page, i / COLS, i % COLS, ids[n], r.can_lean()])
			r.queue_free()
			spr.queue_free()
			await process_frame
		img.save_png("%s/board_%d.png" % [a[0], page])
		page += 1
	quit()
