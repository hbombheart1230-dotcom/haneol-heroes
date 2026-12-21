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
## 결과 줄: [horse] … (발굽 높이·디딘 발 보폭 run_px_per_sec)

const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const Rig := preload("res://tools/live3d/horse_mount_rig.gd")
const Pack := preload("res://tools/live3d/pack_model.gd")
const KEY_STEP := 1.0 / 30.0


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
		var a := _clip(d, clip, spec, pose, hap, x, hips_rest)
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
	d.run_px_per_sec = _stride(pose, hap, c, float(dur.get("run", 0.0)), d)
	for node in model.find_children("*", "", true, false):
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


## 동작 하나: 원래 동작(기수)에 말을 섞는다. run은 말 질주 cycles바퀴 + 기수는 spec.rider 동작.
func _clip(d: Live3DHeroData, clip: Dictionary, spec: Dictionary, pose: Pose, hap: AnimationPlayer,
		x: Transform3D, hips_rest: Transform3D) -> Animation:
	var horse_anim := hap.get_animation(StringName(spec["anim"]))
	var rider_clip := d.clip(String(spec.get("rider", clip["key"])))
	var rider := load(String(rider_clip["file"])) as Animation
	var rwin := ClipSlicer.window(rider_clip, rider.length)
	var cycles := int(spec.get("cycles", 0))
	var length := horse_anim.length * cycles if cycles > 0 else rider.length
	var win := Vector2(0.0, length) if cycles > 0 else ClipSlicer.window(clip, rider.length)
	var loop := bool(clip.get("loop", false))
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var skel_path := d.skeleton_path
	var hips_path := NodePath("%s:Hips" % skel_path)
	var tracks := {}  # 뼈 이름 → [위치, 회전, 크기] 트랙
	for name in ["Hips"] + Pose.part_names(pose.cfg).map(func(p: String) -> String: return Rig.PREFIX + p):
		var tr: Array = []
		for type in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			if name == "Hips" and type == Animation.TYPE_SCALE_3D:
				continue
			var t := a.add_track(type)
			a.track_set_path(t, NodePath("%s:%s" % [skel_path, name]))
			tr.append(t)
		tracks[name] = tr
	for t in rider.get_track_count():  # 기수 윗몸: Hips 말고 그대로 (run은 rider 동작을 길이에 맞춰)
		var type := rider.track_get_type(t)
		if rider.track_get_path(t) == hips_path or type not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D]:
			continue
		var nt := a.add_track(type)
		a.track_set_path(nt, rider.track_get_path(t))
		_copy_keys(rider, t, a, nt, cycles > 0, rwin, length)
	var n := maxi(ceili(length / KEY_STEP), 1)
	for i in n + 1:
		var t := minf(i * KEY_STEP, length)
		var u := clampf((t - win.x) / maxf(win.y - win.x, 0.0001), 0.0, 1.0)
		var reps := cycles if cycles > 0 else (maxi(roundi((win.y - win.x) / horse_anim.length), 1) if loop else 1)
		var ht := fmod(u * reps, 1.0) * horse_anim.length if loop and u < 1.0 else u * horse_anim.length
		var f := pose.frame(pose.model_pose(horse_anim, ht))
		var g: Transform3D = x * (f["Hips"] as Transform3D) * x.affine_inverse() * hips_rest
		a.position_track_insert_key(tracks["Hips"][0], t, g.origin)
		a.rotation_track_insert_key(tracks["Hips"][1], t, g.basis.get_rotation_quaternion())
		for p: String in Pose.part_names(pose.cfg):
			var gb: Transform3D = x * (f[p] as Transform3D) * Transform3D(Basis.IDENTITY, Pose.part_joint(pose.cfg, p))
			var tr: Array = tracks[Rig.PREFIX + p]
			a.position_track_insert_key(tr[0], t, gb.origin)
			a.rotation_track_insert_key(tr[1], t, gb.basis.get_rotation_quaternion())
			a.scale_track_insert_key(tr[2], t, gb.basis.get_scale())
	return a


## 기수 트랙 옮기기: stretch면 rider 구간(rwin)을 새 길이에 맞춰 늘이고, 아니면 키 그대로.
static func _copy_keys(src: Animation, t: int, dst: Animation, nt: int, stretch: bool, rwin: Vector2, length: float) -> void:
	var type := src.track_get_type(t)
	if not stretch:
		for k in src.track_get_key_count(t):
			dst.track_insert_key(nt, src.track_get_key_time(t, k), src.track_get_key_value(t, k))
		return
	var n := maxi(ceili(length / KEY_STEP), 1)
	for i in n + 1:
		var ot := minf(i * KEY_STEP, length)
		var st := ClipSlicer.source_time(ot, rwin, length)
		match type:
			Animation.TYPE_POSITION_3D:
				dst.position_track_insert_key(nt, ot, src.position_track_interpolate(t, st))
			Animation.TYPE_ROTATION_3D:
				dst.rotation_track_insert_key(nt, ot, src.rotation_track_interpolate(t, st))
			Animation.TYPE_SCALE_3D:
				dst.scale_track_insert_key(nt, ot, src.scale_track_interpolate(t, st))


## 디딘 발 보폭: run 한 바퀴에서 땅에 닿은 발굽(가장 낮은 높이 + 3cm 안)이 뒤로 가는 빠르기 (게임에서 run을 구운 시트 길이
## game_len으로 늘여 1배 재생할 때) → px/s (frame ÷ ortho_size). 발이 붙어 보이는 이동 빠르기 = 재생 1배일 때 이 값.
func _stride(pose: Pose, hap: AnimationPlayer, c: Dictionary, game_len: float, d: Live3DHeroData) -> float:
	var spec: Dictionary = c["clips"]["run"]
	var anim := hap.get_animation(StringName(spec["anim"]))
	var native := anim.length * int(spec.get("cycles", 1))
	var n := 120
	var dt := anim.length / n
	var legs: Array = (c["legs"] as Array).map(func(l: Dictionary) -> String: return String(l["name"]))
	var pts: Array = []
	var low := INF
	for i in n + 1:
		var f := pose.frame(pose.model_pose(anim, dt * i))
		var row := {}
		for l: String in legs:
			row[l] = f[l + "_hoof"]
			low = minf(low, (f[l + "_hoof"] as Vector3).y)
		pts.append(row)
	var speeds := PackedFloat32Array()
	for l: String in legs:
		var floor_y := INF
		for row: Dictionary in pts:
			floor_y = minf(floor_y, (row[l] as Vector3).y)
		print("[horse] hoof %s lowest %.3f (all %.3f)" % [l, floor_y, low])
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1][l]
			var b: Vector3 = pts[i][l]
			if b.y > floor_y + 0.03 or b.z >= a.z:
				continue
			speeds.append((a.z - b.z) / dt)
	var s := Array(speeds)
	s.sort()
	var ground: float = s[s.size() / 2] if not s.is_empty() else 0.0  # m/s, 원본 재생 1배
	var stretch := native / game_len if game_len > 0.0 else 1.0  # 게임은 run을 시트 길이로 늘인다
	var px := ground * stretch * float(d.frame) / d.ortho_size
	print("[horse] stride ground %.3f m/s native %.3f s game %.3f s → run_px_per_sec %.1f" % [ground, native, game_len, px])
	return snappedf(px, 0.1)
