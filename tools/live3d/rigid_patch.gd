extends SceneTree
## 가공 모델(model.scn)에 굽기 작업의 "rigid"(무기 → 손뼈 하나)를 바로 적용한다 (12-13 '칼이 구부러짐').
## pack_model --stage=2도 같은 일을 하지만 Meshy 원본(.glb)이 있어야 한다. 원본 없이 이미 가공된 모델만 고칠 때 쓴다.
## 묶기·모으기(cut)는 몇 번 해도 같다. 작업 JSON의 rigid가 정본이라 다음 pack 때도 그대로 들어간다.
##   godot --headless --path . -s res://tools/live3d/rigid_patch.gd -- four_garrisons_chief [biryeo_chieftain ...]

const Pack := preload("res://tools/live3d/pack_model.gd")


func _initialize() -> void:
	for n in OS.get_cmdline_user_args():
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))
		var cfg: Dictionary = job.get("rigid", {})
		if cfg.is_empty():
			print("RIGID %s: 작업에 rigid 없음" % n)
			continue
		var d := load(Pack.data_path(job, n)) as Live3DHeroData
		var model: Node = (load(d.model_path) as PackedScene).instantiate()
		var count := RigidWeapon.apply(model, cfg)
		for node in model.find_children("*", "", true, false):
			node.owner = model
		var ps := PackedScene.new()
		ps.pack(model)
		var err := ResourceSaver.save(ps, d.model_path, ResourceSaver.FLAG_COMPRESS)
		print("RIGID %s → %s verts=%d save=%d" % [n, d.model_path, count, err])
		model.free()
	quit()
