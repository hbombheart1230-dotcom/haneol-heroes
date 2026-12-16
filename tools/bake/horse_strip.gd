extends SceneTree
## 말 달리기 플립북 굽기 (12-16 기병 역사 장면, Quaternius LowPoly Animated Animals Horse.fbx CC0 — 원본은 저장소 밖, haneol-assets).
## 옆에서 조금 내려다본 직교 카메라로 Run 동작을 N칸 찍어 가로 띠 PNG 하나로. 색은 굽고 나서 먹빛으로 (tools/bake/horse_ink.py).
## godot --path . -s res://tools/bake/horse_strip.gd -- <fbx res 경로> <출력 png> [칸 수=8] [칸 크기=256] [내려다봄 도=25]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var src: String = a[0]
	var out: String = a[1]
	var n := int(a[2]) if a.size() > 2 else 8
	var cell := int(a[3]) if a.size() > 3 else 256
	var pitch := float(a[4]) if a.size() > 4 else 25.0
	var vp := SubViewport.new()
	vp.size = Vector2i(cell, cell)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var horse := (load(src) as PackedScene).instantiate() as Node3D
	vp.add_child(horse)
	var aabb := _bounds(horse)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(aabb.size.y, aabb.size.z) * 1.1 if aabb.size.z > 0.0 else 3.0  # 옆에서: 몸 길이(z)·키(y)
	var c := aabb.get_center()
	cam.position = c + Vector3(cos(deg_to_rad(pitch)), sin(deg_to_rad(pitch)), 0) * 20.0  # 말 옆(+x)에서 조금 내려다봄
	vp.add_child(cam)
	cam.look_at(c)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	env.environment.ambient_light_energy = 0.7
	vp.add_child(env)
	var ap := horse.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var clip := ""
	for nm in ap.get_animation_list():
		if nm.to_lower().ends_with("run"):
			clip = nm
	print("[horse] clips %s use %s aabb %s" % [ap.get_animation_list(), clip, aabb])
	ap.play(clip)
	ap.pause()
	var length := ap.get_animation(clip).length
	var strip := Image.create(cell * n, cell, false, Image.FORMAT_RGBA8)
	for i in n:
		ap.seek(length * float(i) / n, true)
		for f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i(i * cell, 0))
	strip.save_png(out)
	print("[horse] saved %s (%d frames, clip %.2fs)" % [out, n, length])
	quit()


func _bounds(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "VisualInstance3D", true, false):
		var v := m as VisualInstance3D
		var b := v.global_transform * v.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
