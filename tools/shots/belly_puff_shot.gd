extends SceneTree
## 배 부풀리기(Live3DRig.set_puff) 정지 그림: 0 ~ 1.3을 나란히 (27 오이당).
## godot --path . --resolution 2000x1050 -s res://tools/shots/belly_puff_shot.gd -- <out.png> <적 id> [flash]

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")
const PUFFS: Array[float] = [0.0, 0.25, 0.5, 0.75, 1.0, 1.3]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData
	var all: Array = []
	var flash := -1
	for i in PUFFS.size() * 2:
		var r: Node = RIG.new()
		root.add_child(r)
		r.setup(d, {})
		var s := Sprite2D.new()
		s.material = EnemySprite3D.material_for(load("res://data/enemies/%s.tres" % a[1]), d, null)
		if a.size() > 2 and i % PUFFS.size() == 4:  # 치기 직전 번쩍임
			s.modulate = Color(1.6, 1.6, 1.6)
			flash = i
		s.texture = r.texture()
		s.scale = Vector2.ONE * 620.0 / s.texture.get_width()
		s.position = Vector2(170 + 330 * (i % PUFFS.size()), 250 + 520 * (i / PUFFS.size()))
		root.add_child(s)
		all.append(r)
	for f in 30:
		for i in all.size():
			all[i].set_facing(Vector2.DOWN if i < PUFFS.size() else Vector2(1, 0.3), 1.0)
			all[i].play_body("idle", false, 0.0, 0.0)
			all[i].set_puff(PUFFS[i % PUFFS.size()], 0.66 if flash >= 0 and i % PUFFS.size() == 4 else 1.0)
		await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
