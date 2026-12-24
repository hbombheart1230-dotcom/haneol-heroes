extends SceneTree
## 바닥 장판 재질 칸 그림 (27): 줄 = 재질, 칸 = 철퍽 · 퍼짐 · 다 퍼짐 · 밟음 · 마름. 실제 전장 바닥 위.
## godot --path . --resolution 1500x1240 -s res://tools/shots/patch_board.gd -- <out.png> <재질+재질…> [바닥 그림]

const AGES: Array[float] = [0.07, 0.16, 1.6, 2.3, 3.0]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	VfxRng.seed_for_test(4)
	var bg := Sprite2D.new()
	bg.texture = load(a[2] if a.size() > 2 else "res://assets/backgrounds/chochungdo_pond.png")
	bg.scale = Vector2.ONE * 1.5
	bg.position = Vector2(750, 620)
	root.add_child(bg)
	await InkNoise.texture().changed  # 잡음 그림이 다 만들어진 뒤에
	var all: Array[PatchFloor] = []
	var kinds := a[1].split("+")
	for y in kinds.size():
		for x in AGES.size():
			var n := Node2D.new()
			n.position = Vector2(150 + 300 * x, 160 + 305 * y)
			root.add_child(n)
			all.append(PatchFloor.make(n, load("res://data/vfx/patch/%s.tres" % kinds[y]), 130.0))
	for f in 40:
		for i in all.size():
			var x := i % AGES.size()
			var foot := Vector2(-18, 14) if x == 3 and f < 32 else Vector2.INF
			all[i].look_at_time(AGES[x] + f / 600.0, 9.0 if x < 4 else 0.28, 0.6, foot, 1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
