extends SceneTree
## 배 부풀리기(Live3DRig.set_puff) 정지 그림: 0 ~ 1.3을 나란히 (27 오이당).
## godot --path . --resolution 1200x800 -s res://tools/shots/belly_puff_shot.gd -- <out.png> <적 id>

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")
const PUFFS: Array[float] = [0.0, 0.25, 0.5, 0.75, 1.0, 1.3]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData
	var all: Array = []
	for i in PUFFS.size() * 2:
		var r: Node = RIG.new()
		root.add_child(r)
		r.setup(d, {})
		var s := Sprite2D.new()
		s.texture = r.texture()
		s.scale = Vector2.ONE * 380.0 / s.texture.get_width()
		s.position = Vector2(100 + 200 * (i % PUFFS.size()), 200 + 400 * (i / PUFFS.size()))
		root.add_child(s)
		all.append(r)
	for f in 30:
		for i in all.size():
			all[i].set_facing(Vector2.DOWN if i < PUFFS.size() else Vector2(1, 0.3), 1.0)
			all[i].set_puff(PUFFS[i % PUFFS.size()])
		await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
