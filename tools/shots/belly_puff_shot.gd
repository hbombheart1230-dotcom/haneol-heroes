extends SceneTree
## 배 부풀리기(Live3DRig.set_puff) 정지 그림: 0 · 0.5 · 1 · 1.5 · 2 · 3을 나란히 (27 오이당).
## godot --path . --resolution 1200x800 -s res://tools/shots/belly_puff_shot.gd -- <out.png> <적 id>

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")
const PUFFS: Array[float] = [0.0, 0.5, 1.0, 1.5, 2.0, 3.0]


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
	var sk: Skeleton3D = all[4].pivot.find_children("*", "Skeleton3D", true, false)[0]
	sk.skeleton_updated.connect(func() -> void:
		for b: String in ["Hips", "Spine02", "Spine01", "Spine"]:
			print("PUFF %s %s" % [b, sk.get_bone_global_pose(sk.find_bone(b)).basis.get_scale()]), CONNECT_ONE_SHOT)
	for m: MeshInstance3D in all[4].pivot.find_children("*", "MeshInstance3D", true, false):
		var arr := m.mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var sum := {}
		for i in bones.size():
			var n: Variant = m.skin.get_bind_name(bones[i]) if m.skin and m.skin.get_bind_name(bones[i]) != &"" else sk.get_bone_name(m.skin.get_bind_bone(bones[i]) if m.skin else bones[i])
			sum[n] = float(sum.get(n, 0.0)) + w[i]
		print("PUFF 무게 %s %s" % [m.name, sum])
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
