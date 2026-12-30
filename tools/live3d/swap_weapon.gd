extends SceneTree
## 가공 모델의 손에 든 것을 다른 소품으로 바꾼다 (12-29 여진 기마: 활을 들고 베던 것 → 칼을 쥐고 활은 등에).
## 굽기 작업의 "rigid" 가운데 "hide"가 있는 것만 주먹 속으로 거두고, "prop"을 붙이고, 동작의 "live_level"을 새긴다.
## rigid_patch.gd와 달리 나머지 "rigid"는 다시 하지 않는다: 말 탄 모델은 그 "Hips" 항목이 말 다리를 엉덩이뼈로 되돌린다.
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
		for cfg: Dictionary in job["rigid"]:
			if cfg.get("hide", false):
				hidden += RigidWeapon.apply(model, cfg)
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
		print("SWAP %s hidden=%d props=%d save=%d" % [n, hidden, props, ResourceSaver.save(ps, d.model_path, ResourceSaver.FLAG_COMPRESS)])
		model.free()
		LevelClip.patch(root, d.model_path, d, job)
	quit()
