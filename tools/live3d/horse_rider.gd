extends SceneTree
## 기마 4종 말 얹기 (12-22): 말에서 내린 기수 3D(data/live3d/<id>.tres)에 4군6진 말 몸 + CC0 질주를 붙인다 (horse_rider_build.gd).
## 동작은 horse_mount.gd와 같은 식 (horse_mount_clip.gd): Hips·말 뼈 = 말 동작, 기수 윗몸 = 원래 동작, 다리 = 앉은 자세 고정.
## 판정·데미지·돌진 동선은 손대지 않는다 — 모습만.
## 로컬 Godot 금지 → Actions: gdunit.yml -f scripts=res://tools/live3d/horse_rider.gd -f hh_env=HH_HORSE_RIDER=yodong_rider
##   결과는 $RUNNER_TEMP/scripts/horse/<out>/ (model.scn, anims/horse_*.res, <id>.tres + also의 같은 설정) → 저장소에 복사.
## 굽기 작업 tools/bake/jobs/<id>.json의 "live3d_horse_rider": horse_job(말 몸을 빌릴 작업), out(새 폴더 이름), seat, scale, ankle, cut, also.
## rider_data_path: 기수 원래 설정 (말을 얹은 뒤 data/live3d가 새 모델을 가리키므로 다시 만들 때 원본은 여기서).
## 굽기 전용(졸병 시트): rider_data(기수 동작을 빌릴 3D 설정), sheet_enemy(시트 길이를 잴 적), dir(APK 밖 폴더), clips(말 동작 더하기).

const Build := preload("res://tools/live3d/horse_rider_build.gd")
const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const Clip := preload("res://tools/live3d/horse_mount_clip.gd")


func _initialize() -> void:
	var id := OS.get_environment("HH_HORSE_RIDER")
	if id != "":
		_run(id)
	else:  # 비면 "live3d_horse_rider"가 있는 작업 모두
		for f in DirAccess.get_files_at("res://tools/bake/jobs"):
			if f.ends_with(".json") and _job(f.get_basename()).has("live3d_horse_rider"):
				_run(f.get_basename())
	quit()


func _run(id: String) -> void:
	var rc: Dictionary = _job(id)["live3d_horse_rider"]
	var hjob := String(rc.get("horse_job", "fg_rider"))
	var hc: Dictionary = _job(hjob)["live3d_horse"]
	var d := (load(String(rc.get("rider_data_path", "res://data/live3d/%s.tres" % String(rc.get("rider_data", id))))) as Live3DHeroData).duplicate(true) as Live3DHeroData
	var rider: Node = (load(d.model_path) as PackedScene).instantiate()
	var hdata := load("res://data/live3d/%s.tres" % hjob) as Live3DHeroData
	var horse_model: Node = (load(hdata.model_path) as PackedScene).instantiate()
	var info := Build.build(rider, horse_model, hc, rc)
	var x: Transform3D = info["x"]
	var hips_rest: Transform3D = info["hips_rest"]
	print("[rider] %s cut verts %d kept tris %d horse mesh→model %s hips %s" % [id, info["cut"], info["kept"],
		(info["check"] as Transform3D), hips_rest])
	var horse: Node = (load(String(hc["horse"])) as PackedScene).instantiate()
	var hap := horse.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var pose := Pose.new()
	pose.setup(hc, horse, hap.get_animation(&"Gallop"), x.affine_inverse() * hips_rest.origin)
	var sheet: SpriteSheetSet = (load("res://data/enemies/%s.tres" % String(rc.get("sheet_enemy", id))) as EnemyData).sprite_sheet
	var dur := EnemySprite3D.durations(sheet, d)
	var folder := String(rc["out"])
	var base := String(rc.get("dir", "res://assets/live3d/" + folder))
	var out := _out_dir(folder, base)
	var specs: Dictionary = (hc["clips"] as Dictionary).merged(rc.get("clips", {}), true)
	var made := {}
	for clip: Dictionary in d.clips:
		var key := String(clip["key"])
		var spec: Dictionary = specs.get(key, {})
		if spec.is_empty():
			continue
		var a := Clip.clip(d, clip, spec, pose, hap, x, hips_rest, info["fixed"])
		print("[rider] %s %s len %.3f save %d" % [id, key, a.length,
			ResourceSaver.save(a, out + "/anims/horse_%s.res" % key, ResourceSaver.FLAG_COMPRESS)])
		made[key] = "%s/anims/horse_%s.res" % [base, key]
	for clip: Dictionary in d.clips:
		if made.has(String(clip["key"])):
			clip["file"] = made[String(clip["key"])]
			if String(clip["key"]) == "run":
				clip.erase("start")
				clip.erase("end")
	d.model_path = base + "/model.scn"
	d.run_px_per_sec = Clip.stride(pose, hap, hc, float(dur.get("run", 0.0)), d)
	for node in rider.find_children("*", "", true, false):
		node.owner = rider
	var ps := PackedScene.new()
	ps.pack(rider)
	print("[rider] %s model save %d run_px %.1f" % [id, ResourceSaver.save(ps, out + "/model.scn", ResourceSaver.FLAG_COMPRESS),
		d.run_px_per_sec])
	for target in [id] + Array(rc.get("also", [])):
		print("[rider] data %s save %d" % [target, ResourceSaver.save(d, out + "/%s.tres" % target)])
	rider.free()
	horse_model.free()
	horse.free()


func _job(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))


func _out_dir(name: String, base: String) -> String:
	var tmp := OS.get_environment("RUNNER_TEMP")
	var dir := tmp.path_join("scripts/horse/%s" % name) if tmp != "" else base
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) + "/anims")
	return dir
