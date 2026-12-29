class_name LevelClip
extends RefCounted
## 3D 동작의 손목을 돌려 손에 든 총이 쏘는 내내 겨눈 쪽을 곧게 본다 (12-29 총병 중장 둘: 총신이 갓 위로 섰다).
## 굽기의 LevelWeapon을 동작 파일(anims/*.res)에 미리 새긴다 — 게임은 아무것도 더 하지 않는다. 몇 번 해도 같다.
## 작업 동작의 "live_level" = LevelWeapon의 "level" 꼴 {"bone", "from", "to"} (3D 전용, 굽는 그림은 "level").
## "keys"가 있으면 앞 대신 시각마다 정한 쪽으로 (AimKeys: 깃대는 세우고, 찌를 때만 눕힌다).

const STEP := 1.0 / 30.0


## yaw = 그 동작의 "live_yaw" (게임이 나중에 돌리는 만큼 미리 거꾸로 겨눈다). 새긴 키 수.
## clear = 앞을 겨누는 대신 몸·바닥을 뚫지 않는 쪽으로 (작업 동작의 "live_clear", ClearClip).
static func apply(host: Node, model: Node3D, clip: Animation, cfg: Dictionary, yaw: float, clear := false) -> int:
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bone := skel.find_bone(String(cfg["bone"]))
	var t := clip.find_track(NodePath("%s:%s" % [model.get_path_to(skel), cfg["bone"]]), Animation.TYPE_ROTATION_3D)
	if bone < 0 or t < 0:
		push_error("LevelClip: %s 뼈·트랙 없음" % cfg["bone"])
		return 0
	host.add_child(model)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = ap.get_path_to(model)
	var lib := AnimationLibrary.new()
	lib.add_animation(&"c", clip)
	ap.add_animation_library(&"", lib)
	ap.play(&"c")
	var forward := model.global_transform.basis * (Basis(Vector3.UP, deg_to_rad(-yaw)) * Vector3.BACK)
	var keys: Array[Quaternion] = []
	var n := ceili(clip.length / STEP)
	var ways: Array[Vector3] = []
	var turn := model.global_transform.basis * Basis(Vector3.UP, deg_to_rad(-yaw))
	if cfg.has("keys"):
		var own: Array[Vector3] = []
		for k in n + 1:
			ap.seek(minf(k * STEP, clip.length), true)
			own.append(ClearClip.gun(model, skel, cfg)[1])
		ways = AimKeys.ways(own, STEP, clip.length, cfg["keys"], turn)
	if clear:
		var seen := []
		for k in n + 1:
			ap.seek(minf(k * STEP, clip.length), true)
			seen.append([ClearClip.gun(model, skel, cfg), ClearClip.body(skel)])
		ways = ClearClip.choose(seen)
	for k in n + 1:
		ap.seek(minf(k * STEP, clip.length), true)
		LevelWeapon.apply(model, skel, cfg, forward if ways.is_empty() else ways[k])
		if cfg.has("side") and not ways.is_empty():
			AimKeys.twist(model, skel, cfg, ways[k], turn * AimKeys.dir(cfg["side_to"]))
		keys.append(skel.get_bone_pose_rotation(bone))
	for k in range(clip.track_get_key_count(t) - 1, -1, -1):
		clip.track_remove_key(t, k)
	for k in n + 1:
		clip.rotation_track_insert_key(t, minf(k * STEP, clip.length), keys[k])
	model.remove_child(ap)
	ap.free()
	host.remove_child(model)
	return keys.size()


## 작업의 동작 가운데 "live_level"·"live_clear"가 있는 것의 파일을 고쳐 저장한다 (같은 파일은 한 번). 고친 파일 수.
static func patch(host: Node, model_path: String, d: Live3DHeroData, job: Dictionary) -> int:
	var done := {}
	for a: Dictionary in job.get("anims", []) + job.get("live_clips", []):
		var clear := a.has("live_clear")
		if not clear and not a.has("live_level"):
			continue
		var file := String(d.clip(String(a["key"])).get("file", ""))
		if file == "" or done.has(file):
			continue
		var model := (load(model_path) as PackedScene).instantiate() as Node3D
		var clip := load(file) as Animation
		print("LEVEL %s keys=%d" % [file, apply(host, model, clip, a["live_clear" if clear else "live_level"], float(a.get("live_yaw", 0.0)), clear)])
		done[file] = ResourceSaver.save(clip, file, ResourceSaver.FLAG_COMPRESS)
		model.free()
	return done.size()
