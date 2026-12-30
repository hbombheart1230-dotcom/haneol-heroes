extends SceneTree
## 가공 모델(model.scn)에 굽기 작업의 "rigid"(무기 → 손뼈 하나)를 바로 적용한다 (12-13 '칼이 구부러짐').
## pack_model --stage=2도 같은 일을 하지만 Meshy 원본(.glb)이 있어야 한다. 원본 없이 이미 가공된 모델만 고칠 때 쓴다.
## 손뼈에 붙인 소품 칼("prop")은 이미 모델 안에 있으므로 작업의 pos·rot으로 자리만 맞춘다 (쌍칼 조장 왼칼이 손에서 떨어져 뜨던 것, 12-29).
## 아직 없는 소품은 새로 붙인다 (활을 등에 멘 채 빈손으로 쏘던 궁수 둘, 총대장의 조총, 12-29).
## 동작의 "live_level"(총을 겨눈 쪽으로, LevelClip)도 이미 꺼낸 anims/*.res에 새긴다.
## "flag"(FlagCloth)가 있으면 깃대에 달린 천만 새 뼈로 흔들리게 한다.
## 묶기·모으기(cut)는 몇 번 해도 같다. 작업 JSON의 rigid가 정본이라 다음 pack 때도 그대로 들어간다.
##   godot --headless --path . -s res://tools/live3d/rigid_patch.gd -- four_garrisons_chief [biryeo_chieftain ...]

const Pack := preload("res://tools/live3d/pack_model.gd")


func _initialize() -> void:
	await process_frame  # 씬트리에 들어간 뒤라야 동작 자세를 잴 수 있다 (LevelClip)
	for n in OS.get_cmdline_user_args():
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))
		var rig: Variant = job.get("rigid", [])
		var list: Array = rig if rig is Array else [rig]  # 두 손 무기면 목록 (pack_model과 같게)
		var props: Variant = job.get("prop", [])
		if list.is_empty() and props.is_empty() and not job.has("arm_rebind") and not job.has("blade_twin"):
			print("RIGID %s: 작업에 rigid·prop·arm_rebind 없음" % n)
			continue
		var d := load(Pack.data_path(job, n)) as Live3DHeroData
		var model: Node = (load(d.model_path) as PackedScene).instantiate()
		var count := 0
		if job.has("arm_rebind"):  # 이미 한 모델이면 건너뛴다 (ArmRebind.DONE)
			count += int(ArmRebind.apply(model, job["arm_rebind"])["arm"])
		if job.has("blade_twin"):
			count += int(BladeTwin.apply(model, job["blade_twin"])["copied"])
		for cfg: Dictionary in list:
			count += RigidWeapon.apply(model, cfg)
		if job.has("flag"):
			count += FlagCloth.apply(model, job["flag"])
		if job.has("mesh_patch"):
			count += MeshPatch.apply(model, job["mesh_patch"])
		count += place_props(model, props if props is Array else [props])
		for node in model.find_children("*", "", true, false):
			if node.owner != null and node.owner != model and not node.owner.scene_file_path.is_empty():
				continue  # 소품 장면 안 노드는 그 장면 것 (pack_model과 같게)
			node.owner = model
		var ps := PackedScene.new()
		ps.pack(model)
		var err := ResourceSaver.save(ps, d.model_path, ResourceSaver.FLAG_COMPRESS)
		print("RIGID %s → %s verts=%d save=%d" % [n, d.model_path, count, err])
		model.free()
		LevelClip.patch(root, d.model_path, d, job)
		if job.has("flag"):  # 깃발 천의 흔들림 (손목을 고친 뒤)
			FlagCloth.patch(root, d.model_path, d, job["flag"])
	quit()


## 모델에 이미 붙은 소품(BoneProp: 뼈 붙임 → 자리 노드)을 작업의 pos·rot으로. 같은 뼈에 여럿이면 적은 차례대로. 맞춘 수.
static func place_props(model: Node, props: Array) -> int:
	var used := {}
	var done := 0
	for item: Dictionary in props:
		var was := done
		for att: BoneAttachment3D in model.find_children("*", "BoneAttachment3D", true, false):
			if used.has(att) or att.bone_name != String(item["bone"]) or att.get_child_count() == 0:
				continue
			used[att] = true
			var p: Array = item.get("pos", [0, 0, 0])
			var r: Array = item.get("rot", [0, 0, 0])
			var at := att.get_child(0) as Node3D
			at.position = Vector3(p[0], p[1], p[2])
			at.rotation_degrees = Vector3(r[0], r[1], r[2])
			done += 1
			break
		if done == was:
			var old := model.find_children("*", "BoneAttachment3D", true, false)
			BoneProp.apply(model, item)
			for att in model.find_children("*", "BoneAttachment3D", true, false):
				if not old.has(att):
					used[att] = true
					done += 1
	return done
