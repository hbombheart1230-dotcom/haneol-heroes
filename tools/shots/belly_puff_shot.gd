extends SceneTree
## 부푸는 예고 견주기 정지 그림 (27 오이당): 가로 = 부푼 정도, 줄 = 가. 배 · 나. 울음주머니 · 다. 온몸 웅크림.
## godot --path . --resolution 2000x1560 -s res://tools/shots/belly_puff_shot.gd -- <out.png> <적 id>

const RIG := preload("res://scripts/art/live3d/live3d_rig.gd")
const PUFFS: Array[float] = [0.0, 0.35, 0.7, 1.0, 1.25]
const ROWS := 3


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData
	var e := load("res://data/enemies/%s.tres" % a[1]) as EnemyData
	var all: Array = []
	for i in PUFFS.size() * ROWS:
		var row := i / PUFFS.size()
		var k := PUFFS[i % PUFFS.size()]
		var r: Node = RIG.new()
		root.add_child(r)
		r.setup(d, {})
		if row == 1:
			_sac(r.pivot.get_child(0), k)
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
			if i < PUFFS.size():
				all[i].set_puff(PUFFS[i % PUFFS.size()])
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()


## 나. 울음주머니: 머리 뼈에 붙은 매끈한 공 (턱 밑, 앞으로).
func _sac(model: Node3D, k: float) -> void:
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var tall := sk.get_bone_global_rest(sk.find_bone(&"Hips")).origin.distance_to(sk.get_bone_global_rest(sk.find_bone(&"neck")).origin)
	var at := BoneAttachment3D.new()
	at.bone_name = "neck"
	sk.add_child(at)
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 48
	s.rings = 24
	b.mesh = s
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/live3d_sac.gdshader")
	m.set_shader_parameter("puff", k)
	b.material_override = m
	at.add_child(b)
	var size := tall * 0.62 * k
	await process_frame
	await process_frame
	b.global_basis = Basis.from_scale(Vector3(1.18, 0.92, 1.0) * maxf(size, 0.0001) * sk.global_basis.get_scale().x)
	var u := sk.global_basis.get_scale().x
	b.global_position = at.global_position + Vector3(0.0, 0.02 * tall * u - size * 0.45 * u, tall * u * (0.28 + 0.2 * k))
	b.visible = k > 0.0
