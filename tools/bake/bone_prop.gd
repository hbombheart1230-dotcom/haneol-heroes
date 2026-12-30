class_name BoneProp
extends RefCounted
## 굽기 때 뼈에 단단히 붙이는 간단한 소품 (북·북채). 작업의 "prop": 항목 하나 또는 목록.
## 항목: {"shape": "drum"|"stick"|"glb"|"glow", "bone", "pos": [x,y,z], "rot": [x,y,z 도], ...}. 길이 단위는 메시 뼈대 단위(Meshy 뼈대는 cm).
##  drum : radius, depth, color, head_color, rope_color — 몸통(나무 결)·가죽 면·밧줄 테두리 둘.
##  stick: radius, length, color — 북채 (뼈에서 위(+Y)로 뻗음).
##  glb  : path(res://…glb), scale — 내려받은 소품 모델을 그대로 얹음 (요동 뿔나팔, 2026-12-08).
## 모델 메시는 건드리지 않고 BoneAttachment3D에 원통을 얹는다.


static func apply(model: Node, cfg) -> void:
	var items: Array = cfg if cfg is Array else [cfg]
	var skel := _find_skeleton(model)
	for item in items:
		if skel == null or skel.find_bone(String(item["bone"])) < 0:
			push_warning("BoneProp: 뼈를 찾지 못함 %s" % item.get("bone"))
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = String(item["bone"])
		skel.add_child(att, true)  # 겹치지 않는 이름: 자동 이름(@…@2)은 저장된 모델의 옛 소품과 같아져 저장할 때 하나가 사라진다 (12-30)
		var root := Node3D.new()
		var p: Array = item.get("pos", [0, 0, 0])
		var r: Array = item.get("rot", [0, 0, 0])
		root.position = Vector3(p[0], p[1], p[2])
		root.rotation_degrees = Vector3(r[0], r[1], r[2])
		att.add_child(root)
		var shape := String(item.get("shape", "drum"))
		if shape == "stick":
			_stick(root, item)
		elif shape == "glb":
			_glb(root, item)
		elif shape == "glow":
			_glow(root, item)
		else:
			_drum(root, item)


static func _drum(root: Node3D, c: Dictionary) -> void:
	var rad := float(c.get("radius", 24.0))
	var depth := float(c.get("depth", 30.0))
	_cyl(root, rad, depth, Vector3.ZERO, _wood(Color(c.get("color", "#7a4a26"))))
	_cyl(root, rad * 0.97, depth * 0.04, Vector3(0, depth * 0.5, 0), _mat(Color(c.get("head_color", "#e2d2a8"))))
	var rope := _mat(Color(c.get("rope_color", "#8a2a22")))
	for y in [-0.36, 0.36]:  # 위·아래 밧줄 테
		_cyl(root, rad * 1.03, depth * 0.07, Vector3(0, depth * y, 0), rope)


static func _stick(root: Node3D, c: Dictionary) -> void:
	var len := float(c.get("length", 45.0))
	_cyl(root, float(c.get("radius", 1.4)), len, Vector3(0, len * 0.5, 0), _mat(Color(c.get("color", "#a9814f"))))


## 빛 한 점 (12-09 대장 서명 색: 먹 단색 대장의 금빛 눈): 그림자·빛을 받지 않는 작은 공. radius, color.
static func _glow(root: Node3D, c: Dictionary) -> void:
	var m := MeshInstance3D.new()
	var sph := SphereMesh.new()
	var r := float(c.get("radius", 3.0))
	sph.radius = r
	sph.height = r * 2.0
	m.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(c.get("color", "#ffc83a"))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)


static func _glb(root: Node3D, c: Dictionary) -> void:
	var scene := load(String(c["path"])) as PackedScene
	if scene == null:
		push_warning("BoneProp: 소품 모델을 못 읽음 %s" % c["path"])
		return
	var n := scene.instantiate() as Node3D
	n.scale = Vector3.ONE * float(c.get("scale", 1.0))
	root.add_child(n)


static func _cyl(parent: Node3D, rad: float, h: float, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = rad
	cyl.bottom_radius = rad
	cyl.height = h
	m.mesh = cyl
	m.position = at
	m.material_override = mat
	parent.add_child(m)


## 나무 결: 한 방향으로 길게 늘인 잡음 무늬 (엔진 기본 FastNoiseLite — 새로 받은 결 없음).
static func _wood(base: Color) -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.frequency = 0.05
	var t := NoiseTexture2D.new()
	t.noise = n
	t.width = 64
	t.height = 512
	t.seamless = true
	var grad := Gradient.new()
	grad.set_color(0, base.darkened(0.35))
	grad.set_color(1, base.lightened(0.15))
	t.color_ramp = grad
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.roughness = 0.85
	return m


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


static func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null
