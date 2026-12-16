extends SceneTree
## 뼈 소품 장면을 내보내는 폴더로 옮긴다 (12-15 S20: assets/models/*는 내보내기에서 빠져 칼·창을 단 3D 정예 6종이
## 폰에서 "모델을 못 읽음 → 구운 그림" + 등장 때 읽기 실패 멈칫 280~300ms).
## 1) assets/models/meshy/props_weapons/<이름>.scn → assets/live3d/props/<이름>.scn (그림은 assets/live3d/props/의 사본으로)
## 2) 이미 만든 3D 모델(model.scn)의 소품 자리를 새 장면으로 바꿔 다시 저장 (설정 .tres·동작은 그대로)
## godot --headless --path . -s res://tools/live3d/props_relocate.gd -- <live3d 폴더 이름,...>
## (그림 사본은 먼저 복사해 --import 해 둔다: katana_albedo.jpg, spear_0~2.jpg)

const SRC := "res://assets/models/meshy/props_weapons/"
const DST := "res://assets/live3d/props/"
const PROPS := ["katana_r", "katana_l", "spear_r"]
const TEX := {
	"res://assets/models/meshy/waegun_elite/animated_Material_0_baseColor.jpg": "res://assets/live3d/props/katana_albedo.jpg",
	"res://assets/models/meshy/yodong_spear/web_Image_0.jpg": "res://assets/live3d/props/spear_0.jpg",
	"res://assets/models/meshy/yodong_spear/web_Image_1.jpg": "res://assets/live3d/props/spear_1.jpg",
	"res://assets/models/meshy/yodong_spear/web_Image_2.jpg": "res://assets/live3d/props/spear_2.jpg",
}


func _initialize() -> void:
	var ok := true
	for p: String in PROPS:
		ok = _move_prop(p) and ok
	var dirs := OS.get_cmdline_user_args()
	for name in (String(dirs[0]).split(",") if not dirs.is_empty() else PackedStringArray()):
		ok = _repoint("res://assets/live3d/%s/model.scn" % name) and ok
	print("RELOCATE ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)


func _move_prop(p: String) -> bool:
	var ps := load(SRC + p + ".scn") as PackedScene
	if ps == null:
		push_error("소품 없음 " + p)
		return false
	var root := ps.instantiate()
	for node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D:
			_remap_mesh(node as MeshInstance3D)
	var out := PackedScene.new()
	out.pack(root)
	var err := ResourceSaver.save(out, DST + p + ".scn", ResourceSaver.FLAG_COMPRESS)
	root.free()
	print("prop ", p, " ", err)
	return err == OK


func _remap_mesh(mi: MeshInstance3D) -> void:
	if mi.mesh:
		var m := mi.mesh.duplicate() as Mesh
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			if mat:
				m.surface_set_material(i, _remap_mat(mat))
		mi.mesh = m
	if mi.material_override:
		mi.material_override = _remap_mat(mi.material_override)
	for i in mi.get_surface_override_material_count():
		var mat := mi.get_surface_override_material(i)
		if mat:
			mi.set_surface_override_material(i, _remap_mat(mat))


## 재질 사본: 그림 속성 가운데 옮길 그림을 가리키는 것만 사본 그림으로.
func _remap_mat(mat: Material) -> Material:
	var c := mat.duplicate() as Material
	for prop in c.get_property_list():
		if prop["type"] != TYPE_OBJECT:
			continue
		var v: Variant = c.get(prop["name"])
		if v is Texture2D and TEX.has((v as Texture2D).resource_path):
			c.set(prop["name"], load(TEX[(v as Texture2D).resource_path]))
	return c


## 모델의 소품 자리(옛 장면을 품은 노드)를 새 장면으로 바꾼다. 이름·자리·순서 그대로.
func _repoint(path: String) -> bool:
	var ps := load(path) as PackedScene
	var root := ps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var n := 0
	var targets := root.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x.scene_file_path.begins_with(SRC))
	for node: Node in targets:  # 먼저 모은다 (바꾸며 지운 노드의 자식을 다시 보지 않게)
		var f := node.scene_file_path
		var fresh := (load(DST + f.get_file()) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		var parent := node.get_parent()
		var at := node.get_index()
		fresh.name = node.name
		fresh.transform = (node as Node3D).transform
		parent.remove_child(node)
		node.free()
		parent.add_child(fresh)
		parent.move_child(fresh, at)
		fresh.owner = root
		n += 1
	var out := PackedScene.new()
	out.pack(root)
	var err := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	root.free()
	print("model ", path, " props ", n, " ", err)
	return err == OK and n > 0
