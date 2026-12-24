extends SceneTree
## 뒤로 넘어짐 칸 그림 (27 오이당): 넘어지는 차례 · 누운 채 · 굴러 일어남. 가진 쓰러짐 동작(hero_dead)은 앞으로 엎어져 못 쓴다.
## godot --path . --resolution 1800x1480 -s res://tools/shots/frog_fall_board.gd -- <out.png> <적 id>

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := (load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData).duplicate() as Live3DHeroData
	var e := load("res://data/enemies/%s.tres" % a[1]) as EnemyData
	var rigs: Array = []
	for i in 18:
		var r: Node = RIG.new()
		root.add_child(r)
		r.setup(d, {})
		r.widen(1.5)
		var s := Sprite2D.new()
		s.texture = r.texture()
		s.material = EnemySprite3D.material_for(e, d, null)
		s.scale = Vector2.ONE * 400.0 / s.texture.get_width()
		s.position = Vector2(130 + 262 * (i % 6), 200 + 330 * (i / 6))
		root.add_child(s)
		var l := Label.new()
		l.position = s.position + Vector2(-60, 130)
		root.add_child(l)
		rigs.append([r, l])
	for f in 40:
		for i in rigs.size():
			var r: Node = rigs[i][0]
			r.set_facing(Vector2(0.45, 1.0), 1.0)
			_pose(r, rigs[i][1], i)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()


## 줄 1 = 넘어지는 차례, 줄 2 = 누운 채 (튐 · 출렁 · 버둥 넷), 줄 3 = 굴러 일어남.
func _pose(r: Node, l: Label, i: int) -> void:
	r.play_body("idle", false, 0.0, 0.0)
	if i < 6:
		var k: float = [0.0, -0.08, 0.2, 0.5, 0.82, 1.0][i]
		r.set_fall(PI * 0.5 * k, 0.34)
		r.set_body(Vector2.ZERO, 0.0, 0.25 * (1.0 if i == 1 else 0.0), 0.4 if i == 1 else 0.0, clampf(k, 0.0, 1.0) * 0.75)
		l.text = ["꿀꺽", "버팀", "넘어감", "넘어감", "넘어감", "쿵"][i]
	elif i < 12:
		var w := (i - 8) * PI * 0.5
		r.set_fall(PI * 0.5 + (0.1 if i == 6 else 0.0), 0.34, 0.22 if i == 6 else 0.0, 0.07 * sin(w) if i > 7 else 0.0)
		r.set_body(Vector2.ZERO, 0.12 * sin(w) if i > 7 else 0.0, 0.0, 0.35 * sin(w) if i > 7 else 0.0, 0.75 if i < 8 else 0.62 + 0.13 * cos(w))
		l.text = "튐" if i == 6 else "출렁" if i == 7 else "버둥 %d" % (i - 7)
	else:
		var k := (i - 12) / 5.0
		r.set_fall(PI * 0.5 * (1.0 - smoothstep(0.45, 1.0, k)), 0.34, 0.0, 1.35 * sin(PI * clampf(k * 1.1, 0.0, 1.0)))
		r.set_body(Vector2.ZERO, 0.0, 0.5 * sin(PI * k), 0.5 * sin(PI * k), 0.75 * (1.0 - k))
		l.text = "일어남 %.1f" % k
