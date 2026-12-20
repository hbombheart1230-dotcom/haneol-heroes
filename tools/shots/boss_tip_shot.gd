extends SceneTree
## 대장 칼끝 고르기 판 (12-20, blade_tip_probe와 짝): 대장 3D 모델을 공격 자세 몇 때로 앞에서 찍고, 후보 칼끝(뼈 + 뼈 좌표)에 점을 찍는다.
## 눈으로 무기 끝에 붙는 후보를 고르는 도구 (전투 화면에 안 나옴).
## godot --path . --resolution 900x900 -s res://tools/shots/boss_tip_shot.gd -- <out> <live3d id> <뼈:x,y,z> [<뼈:x,y,z> …]
## HH_TIP_CLIP=<클립 key> = 그 클립 (없으면 l1_attack 또는 attack).
## 결과: <out>/<id>_<n>.png (n = 공격 클립 몫 0.0~1.0 다섯 때), 점 색 차례: 빨강·파랑·노랑·초록·자홍.

const COLORS := [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN, Color.MAGENTA]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var id: String = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	var d: Resource = load("res://data/live3d/%s.tres" % id)
	var vp := SubViewport.new()
	vp.size = Vector2i(800, 800)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var m: Node3D = (load(d.model_path) as PackedScene).instantiate()
	vp.add_child(m)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var aabb := AABB()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((mi as MeshInstance3D).get_aabb()) if aabb.size != Vector3.ZERO else (mi as MeshInstance3D).get_aabb()
	var h := maxf(aabb.size.y, 0.01)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = h * 2.2
	cam.position = Vector3(aabb.get_center().x, aabb.get_center().y, aabb.get_center().z + h * 4.0)
	vp.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	vp.add_child(light)
	var marks: Array = []
	for k in range(2, a.size()):
		var parts := a[k].split(":")
		var v := parts[1].split(",")
		var bone := sk.find_bone(parts[0])
		var dot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = h * 0.025
		sm.height = h * 0.05
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLORS[(k - 2) % COLORS.size()]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		sm.material = mat
		dot.mesh = sm
		vp.add_child(dot)
		marks.append([bone, Vector3(float(v[0]), float(v[1]), float(v[2])), dot])
	var ap := AnimationPlayer.new()
	m.add_child(ap)
	var clip: Dictionary = {}
	for c: Dictionary in d.clips:
		if c["key"] == OS.get_environment("HH_TIP_CLIP") or (OS.get_environment("HH_TIP_CLIP") == "" and (c["key"] == "l1_attack" or (clip.is_empty() and c["key"] == "attack"))):
			clip = c
	var lib := AnimationLibrary.new()
	var anim := load(clip["file"]) as Animation
	lib.add_animation(&"a", anim)
	ap.add_animation_library(&"", lib)
	ap.root_node = ap.get_path_to(m)
	ap.play(&"a")
	var t0 := float(clip.get("start", 0.0))
	var t1 := float(clip.get("end", anim.length))
	for n in 5:
		ap.seek(lerpf(t0, t1, n / 4.0), true)
		for i in 3:
			await process_frame
		for mk in marks:
			if mk[0] >= 0:
				(mk[2] as Node3D).global_position = sk.global_transform * sk.get_bone_global_pose(mk[0]) * (mk[1] as Vector3)
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s_%d.png" % [out, id, n])
	quit()
