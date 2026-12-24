extends SceneTree
## 뒤로 넘어짐 칸 그림 (27 오이당): 첫 두 줄 = 가진 쓰러짐 동작(hero_dead)의 때마다, 셋째·넷째 줄 = 몸을 뒤로 눕힌 자세 (각 · 버둥 · 구름).
## godot --path . --resolution 1800x1480 -s res://tools/shots/frog_fall_board.gd -- <out.png> <적 id>

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := (load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData).duplicate() as Live3DHeroData
	var clips := d.clips.duplicate(true)
	clips.append({"key": "dead_all", "file": "res://assets/live3d/cc_frog/anims/hero_dead.res", "loop": false})
	d.clips = clips
	var e := load("res://data/enemies/%s.tres" % a[1]) as EnemyData
	var rigs: Array = []
	for i in 24:
		var r: Node = RIG.new()
		root.add_child(r)
		r.setup(d, {})
		r.widen(1.5)
		var s := Sprite2D.new()
		s.texture = r.texture()
		s.material = EnemySprite3D.material_for(e, d, null)
		s.scale = Vector2.ONE * 520.0 / s.texture.get_width()
		s.position = Vector2(150 + 300 * (i % 6), 190 + 365 * (i / 6))
		root.add_child(s)
		var l := Label.new()
		l.position = s.position + Vector2(-60, 130)
		root.add_child(l)
		rigs.append([r, l])
	for f in 40:
		for i in rigs.size():
			var r: Node = rigs[i][0]
			r.set_facing(Vector2(0.45, 1.0), 1.0)
			if i < 12:
				var t := 0.35 * i
				r.play_body("dead_all", false, t, 0.0)
				(rigs[i][1] as Label).text = "hero_dead %.2f" % t
			elif i < 18:
				var k: float = [0.12, 0.35, 0.65, 1.0, 1.0, 1.0][i - 12]
				r.play_body("idle", false, 0.0, 0.0)
				r.set_fall(PI * 0.5 * k, 0.34, 0.16 if i == 16 else 0.0)
				r.set_body(Vector2.ZERO, 0.0, 0.0, 0.0, 0.7 * k)
				(rigs[i][1] as Label).text = "lie %.2f" % k
			else:
				r.play_body("run", false, 0.16 * (i - 18), 0.0)
				r.set_fall(PI * 0.5, 0.34, 0.0, [0.0, 0.0, 0.12, -0.12, 0.6, 1.2][i - 18])
				(rigs[i][1] as Label).text = "kick/roll %d" % i
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
