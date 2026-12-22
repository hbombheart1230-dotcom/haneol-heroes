extends RefCounted
## 기마 동작 만들기 (horse_mount.gd·horse_rider.gd 공용, 12-22): 기수 동작 + CC0 말 동작(horse_mount_pose.gd) → 한 동작.
## fixed: 뼈 이름 → 고정 로컬 회전 (말에 앉힌 기수 다리, horse_rider_build.gd). 그 뼈의 기수 트랙은 버리고 이 값 하나로.
## hips_scale: 기수 Hips 크기 (1이 아니면 크기 트랙을 넣는다 — 앉힌 기수를 말에 맞게 줄임).

const Pose := preload("res://tools/live3d/horse_mount_pose.gd")
const Rig := preload("res://tools/live3d/horse_mount_rig.gd")
const KEY_STEP := 1.0 / 30.0


## 동작 하나: 원래 동작(기수)에 말을 섞는다. run은 말 질주 cycles바퀴 + 기수는 spec.rider 동작.
static func clip(d: Live3DHeroData, clip: Dictionary, spec: Dictionary, pose: Pose, hap: AnimationPlayer,
		x: Transform3D, hips_rest: Transform3D, fixed: Dictionary = {}) -> Animation:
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
			if name == "Hips" and type == Animation.TYPE_SCALE_3D and hips_rest.basis.get_scale().is_equal_approx(Vector3.ONE):
				continue
			var t := a.add_track(type)
			a.track_set_path(t, NodePath("%s:%s" % [skel_path, name]))
			tr.append(t)
		tracks[name] = tr
	for t in rider.get_track_count():  # 기수 윗몸: Hips 말고 그대로 (run은 rider 동작을 길이에 맞춰)
		var type := rider.track_get_type(t)
		if rider.track_get_path(t) == hips_path or type not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D]:
			continue
		if type == Animation.TYPE_ROTATION_3D and fixed.has(rider.track_get_path(t).get_concatenated_subnames()):
			continue  # 앉힌 다리: 아래에서 고정 회전 하나로
		var nt := a.add_track(type)
		a.track_set_path(nt, rider.track_get_path(t))
		copy_keys(rider, t, a, nt, cycles > 0, rwin, length)
	for bone: String in fixed:
		var ft := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(ft, NodePath("%s:%s" % [skel_path, bone]))
		a.rotation_track_insert_key(ft, 0.0, fixed[bone])
		a.rotation_track_insert_key(ft, length, fixed[bone])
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
		if (tracks["Hips"] as Array).size() > 2:
			a.scale_track_insert_key(tracks["Hips"][2], t, hips_rest.basis.get_scale())
		for p: String in Pose.part_names(pose.cfg):
			var gb: Transform3D = x * (f[p] as Transform3D) * Transform3D(Basis.IDENTITY, Pose.part_joint(pose.cfg, p))
			var tr: Array = tracks[Rig.PREFIX + p]
			a.position_track_insert_key(tr[0], t, gb.origin)
			a.rotation_track_insert_key(tr[1], t, gb.basis.get_rotation_quaternion())
			a.scale_track_insert_key(tr[2], t, gb.basis.get_scale())
	return a


## 기수 트랙 옮기기: stretch면 rider 구간(rwin)을 새 길이에 맞춰 늘이고, 아니면 키 그대로.
static func copy_keys(src: Animation, t: int, dst: Animation, nt: int, stretch: bool, rwin: Vector2, length: float) -> void:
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
static func stride(pose: Pose, hap: AnimationPlayer, c: Dictionary, game_len: float, d: Live3DHeroData) -> float:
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
