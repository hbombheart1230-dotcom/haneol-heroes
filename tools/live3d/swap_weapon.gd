extends SceneTree
## 가공 모델의 손에 든 것을 다른 소품으로 바꾼다 (12-29 여진 기마: 활을 들고 베던 것 → 칼을 쥐고 활은 등에).
## 굽기 작업의 "rigid" 가운데 "hide"가 있는 것만 주먹 속으로 거두고, "prop"을 붙이고, 동작의 "live_level"을 새긴다.
## rigid_patch.gd와 달리 나머지 "rigid"는 다시 하지 않는다: 말 탄 모델은 그 "Hips" 항목이 말 다리를 엉덩이뼈로 되돌린다.
## 되돌릴 때는 저장소의 model.scn에서 시작한다. 원본부터 다시 가공하면(pack_model → horse_mount → 이것) 지금 모델과 같지 않다:
## 세모 줄이기(decimate_models.gd)가 빠지고, "Horse_Tail7" 묶기는 말 뼈가 생기기 전에 지나가 버린다 (77ec17d5f처럼 따로).
## 몇 번 해도 같다. pack_model도 같은 작업 값을 쓴다.
##   godot --headless --path . -s res://tools/live3d/swap_weapon.gd -- fg_rider [...]

const Pack := preload("res://tools/live3d/pack_model.gd")
const Patch := preload("res://tools/live3d/rigid_patch.gd")


func _initialize() -> void:
	await process_frame  # 씬트리에 들어간 뒤라야 동작 자세를 잴 수 있다 (LevelClip)
	for n in OS.get_cmdline_user_args():
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))
		var d := load(Pack.data_path(job, n)) as Live3DHeroData
		var model: Node = (load(d.model_path) as PackedScene).instantiate()
		var hidden := 0
		var folded := 0
		for cfg: Dictionary in job["rigid"]:
			if cfg.get("hide", false):
				hidden += RigidWeapon.apply(model, cfg)
				folded += _drop_folded(model, cfg["hide_point"])
		var bones: Array = (job["prop"] as Array).map(func(p: Dictionary) -> String: return String(p["bone"]))
		for att: BoneAttachment3D in model.find_children("*", "BoneAttachment3D", true, false):
			if not bones.has(String(att.bone_name)):  # 다른 뼈로 옮긴 소품의 옛 자리 (12-30 활: 엉덩이 → 등)
				att.get_parent().remove_child(att)
				att.free()
		var props := Patch.place_props(model, job["prop"])
		for node in model.find_children("*", "", true, false):
			if node.owner != null and node.owner != model and not node.owner.scene_file_path.is_empty():
				continue  # 소품 장면 안 노드는 그 장면 것 (pack_model과 같게)
			node.owner = model
		var ps := PackedScene.new()
		ps.pack(model)
		print("SWAP %s hidden=%d folded=%d props=%d save=%d" % [n, hidden, folded, props, ResourceSaver.save(ps, d.model_path, ResourceSaver.FLAG_COMPRESS)])
		model.free()
		LevelClip.patch(root, d.model_path, d, job)
	quit()


## 거둔 것이 한 점으로 접힌 세모(안 보임)를 목록에서 뺀다. 뺀 세모 수.
static func _drop_folded(model: Node, point: Array) -> int:
	var at := Vector3(point[0], point[1], point[2])
	var gone := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var src := mi.mesh as ArrayMesh
		if src == null or mi.skin == null:
			continue
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for t in range(0, idx.size() - 2, 3):
				if v[idx[t]].is_equal_approx(at) and v[idx[t + 1]].is_equal_approx(at) and v[idx[t + 2]].is_equal_approx(at):
					gone += 1
				else:
					keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
			arr[Mesh.ARRAY_INDEX] = keep
			var eight := (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() == v.size() * 8
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
			out.surface_set_material(s, src.surface_get_material(s))
		mi.mesh = out
	return gone
