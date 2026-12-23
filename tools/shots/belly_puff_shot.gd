extends SceneTree
## 부푸는 예고 견주기 정지 그림 (27 오이당): 가로 = 부푼 정도, 줄 = 가. 배 · 나. 울음주머니 · 다. 온몸 웅크림.
## godot --path . --resolution 2000x1560 -s res://tools/shots/belly_puff_shot.gd -- <out.png> <적 id>

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")
const PUFFS: Array[float] = [0.0, 0.35, 0.7, 1.0, 1.25]
## 가운데 (골반→목 몫, 앞으로 내민 몫), 다 부푼 반지름 ÷ 골반~목.
const TRY: Array[Vector3] = [Vector3(0.27, 0.18, 1.05), Vector3(1.02, 0.42, 0.72), Vector3.ZERO]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData
	var e := load("res://data/enemies/%s.tres" % a[1]) as EnemyData
	var all: Array = []
	for i in PUFFS.size() * TRY.size():
		var row := i / PUFFS.size()
		var k := PUFFS[i % PUFFS.size()]
		var r: Node = RIG.new()
		root.add_child(r)
		r.setup(d, {})
		if row < 2:
			r.pivot.get_child(0).set_meta(&"belly_try", TRY[row])
		var s := Sprite2D.new()
		s.texture = r.texture()
		s.material = EnemySprite3D.material_for(e, d, null)
		var one := 560.0 / s.texture.get_width()
		s.scale = Vector2(one, one) if row < 2 else Vector2(one * (1.0 + 0.16 * k), one * (1.0 - 0.2 * k))
		s.position = Vector2(170 + 310 * (i % PUFFS.size()), 215 + 395 * row + (0.0 if row < 2 else 40.0 * k))
		root.add_child(s)
		all.append(r)
	for f in 30:
		for i in all.size():
			all[i].set_facing(Vector2.DOWN, 1.0)
			all[i].play_body("idle", false, 0.0, 0.0)
			if i < PUFFS.size() * 2:
				all[i].set_puff(PUFFS[i % PUFFS.size()])
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
