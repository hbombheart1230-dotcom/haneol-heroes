extends SceneTree
## 기마 적 3D에 CC0 말의 진짜 질주를 심는다 (12-21 사용자 "4군6진 기마병 말이 완전 회전목마" → 안 '가').
## 가공 모델(assets/live3d/<id>/model.scn)에 말 뼈를 더하고 몸통 꼭짓점을 다시 묶은 뒤 (horse_mount_rig.gd),
## 설정의 동작마다 말 동작을 섞은 새 동작 anims/horse_<키>.res를 만든다 (horse_mount_pose.gd):
##   Hips(말 몸통 + 기수) 트랙 = 말 몸통을 따라감, 말 뼈 트랙 = 다리·목·꼬리, 기수 윗몸 트랙 = 원래 동작 그대로.
##   run은 원래 동작(걷는 사람) 대신: 말 질주 cycles바퀴 + 기수 윗몸은 idle 동작.
## 판정·데미지·돌진 동선(gallop_run.gd)은 손대지 않는다 — 모습만. 기수 무기 손뼈 묶기는 model.scn 그대로 이어진다.
## 로컬 Godot 금지(12-21) → Actions에서: gdunit.yml -f scripts=res://tools/live3d/horse_mount.gd -f hh_env=HH_HORSE_JOB=fg_rider
##   결과는 $RUNNER_TEMP/scripts/horse/<id>/ (아티팩트 gdunit-scripts) → 같은 경로로 저장소에 복사. RUNNER_TEMP가 없으면 저장소에 바로.
## 같은 원본에 두 번 돌리지 않는다 (model.scn이 이미 말 뼈를 가졌으면 멈춤 — 깨끗한 model.scn은 git에서 되돌려 쓴다).
## 여진 기마(fg_rider)는 이 뒤에 swap_weapon.gd를 돌려야 칼을 쥐고 활이 안장에 걸린다.
## 결과 줄: [horse] … (발굽 높이·디딘 발 보폭 run_px_per_sec)

const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const Rig := preload("res://tools/live3d/horse_mount_rig.gd")
const Pack := preload("res://tools/live3d/pack_model.gd")
const Clip := preload("res://tools/live3d/horse_mount_clip.gd")


func _initialize() -> void:
	var id := OS.get_environment("HH_HORSE_JOB")
	_run(id if id != "" else "fg_rider")
	quit()


func _run(id: String) -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))
	var c: Dictionary = job["live3d_horse"]
	var d := (load(Pack.data_path(job, id)) as Live3DHeroData).duplicate(true) as Live3DHeroData
	var model: Node = (load(d.model_path) as PackedScene).instantiate()
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	if skel.find_bone(Rig.PREFIX + "FL0") >= 0:
		push_error("[horse] %s: model.scn already has horse bones — restore it from git first" % id)
		return
	var hips_rest := skel.get_bone_rest(skel.find_bone("Hips"))
	var info := Rig.apply(model, c)
	var x: Transform3D = info["x"]
	print("[horse] %s moved verts %d anchor %s x_scale %s" % [id, info["moved"], info["anchor"], x.basis.get_scale()])
	var horse: Node = (load(String(c["horse"])) as PackedScene).instantiate()
	var hap := horse.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var pose := Pose.new()
	pose.setup(c, horse, hap.get_animation(&"Gallop"), info["anchor"])
	var sheet: SpriteSheetSet = (load("res://data/enemies/%s.tres" % id) as EnemyData).sprite_sheet
	var dur := EnemySprite3D.durations(sheet, d)
	var out := _out_dir(id)
	var made := {}
	for clip: Dictionary in d.clips:
		var key := String(clip["key"])
		var spec: Dictionary = (c["clips"] as Dictionary).get(key, {})
		if spec.is_empty():
			continue
		var a := Clip.clip(d, clip, spec, pose, hap, x, hips_rest)
		var res := "res://assets/live3d/%s/anims/horse_%s.res" % [id, key]
		print("[horse] %s %s len %.3f save %d" % [id, key, a.length,
			ResourceSaver.save(a, out + "/anims/horse_%s.res" % key, ResourceSaver.FLAG_COMPRESS)])
		made[key] = res
	for clip: Dictionary in d.clips:
		if made.has(String(clip["key"])):
			clip["file"] = made[String(clip["key"])]
			if String(clip["key"]) == "run":
				clip.erase("start")
				clip.erase("end")
	d.run_px_per_sec = Clip.stride(pose, hap, c, float(dur.get("run", 0.0)), d)
	for node in model.find_children("*", "", true, false):
		var up := node.get_parent()
		while up != model and up.scene_file_path == "":
			up = up.get_parent()
		if up == model:  # 소품 씬(활·칼) 속 노드는 그 씬이 주인
			node.owner = model
	var ps := PackedScene.new()
	ps.pack(model)
	print("[horse] %s model save %d data save %d run_px %.1f" % [id, ResourceSaver.save(ps, out + "/model.scn",
		ResourceSaver.FLAG_COMPRESS), ResourceSaver.save(d, out + "/" + Pack.data_path(job, id).get_file()), d.run_px_per_sec])
	model.free()
	horse.free()


func _out_dir(id: String) -> String:
	var tmp := OS.get_environment("RUNNER_TEMP")
	var dir := tmp.path_join("scripts/horse/%s" % id) if tmp != "" else "res://assets/live3d/%s" % id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) + "/anims")
	return dir
