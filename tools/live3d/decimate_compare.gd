extends SceneTree
## 면 줄이기 전후 실루엣 한 장 (12-08): 원본·줄인 모델을 굽기와 같은 직교 카메라로 나란히, 두 방향(앞·옆)씩.
## 창 모드: godot --path . -s res://tools/live3d/decimate_compare.gd -- <원본.glb> <줄인.glb> <출력.png> [ortho=2.6]

const CELL := 448


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var ortho := float(a[3]) if a.size() > 3 else 2.6
	var sheet := Image.create(CELL * 4, CELL, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.93, 0.91, 0.86))
	var col := 0
	for path in [a[0], a[1]]:
		for yaw in [0.0, PI * 0.5]:
			var img: Image = await _shot(path, yaw, ortho)
			sheet.blend_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(col * CELL, 0))
			col += 1
	sheet.save_png(a[2])
	print("COMPARE ", a[2])
	quit()


func _shot(path: String, yaw: float, ortho: float) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL, CELL)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var model: Node3D = (load(path) as PackedScene).instantiate()
	var pivot := Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(model)
	pivot.rotation.y = yaw
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.stop()  # 쉬는 자세 (뼈대 기본 자세)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = ortho
	var pos := Vector3(0, 6.0, 7.0)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.9, 0) - pos, Vector3.UP), pos)
	vp.add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	vp.add_child(sun)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return img
