extends SceneTree
## 광개토 3D 동작 몸 움직임 (12-16 '덩실덩실' 진단): 동작(원본·구간)마다 길이, 몸 돌기(엉덩이 yaw 누적·순 회전),
## 엉덩이 높이(땅 떠남: 시작 대비 최대 오름, 최대 내려앉음), 앞뒤 이동. 30fps로 표본.
## godot --headless --path . -s res://tools/probe/gw_clip_motion.gd -- [anim.res[:start:end] ...]  (비면 광개토 데이터 동작 전부 + 후보)

const DATA := "res://data/live3d/gwanggaeto.tres"


func _initialize() -> void:
	var items: Array = []
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		var d: Resource = load(DATA)
		for c: Dictionary in d.get("clips"):
			items.append([String(c["key"]), String(c["file"]), float(c.get("start", 0.0)), float(c.get("end", -1.0))])
	for a in args:
		var p := String(a).split(":")
		var f := p[0] if p[0].begins_with("res://") else "res://" + p[0]
		items.append([f.get_file().get_basename() + ("" if p.size() < 3 else "[%s-%s]" % [p[1], p[2]]), f,
			float(p[1]) if p.size() > 1 else 0.0, float(p[2]) if p.size() > 2 else -1.0])
	print("CLIP\tkey\tfile\tstart\tend\tlen\tyaw_travel\tyaw_net\trise\tdrop\tfwd\thip_track")
	for it in items:
		_measure(it[0], it[1], it[2], it[3])
	quit()


func _measure(key: String, file: String, t0: float, t1: float) -> void:
	var anim := load(file) as Animation
	if anim == null:
		print("CLIP\t%s\t%s\tLOAD FAIL" % [key, file])
		return
	if t1 < 0.0:
		t1 = anim.length
	var rot := -1
	var pos := -1
	for i in anim.get_track_count():
		var path := String(anim.track_get_path(i))
		if path.to_lower().ends_with(":hips") or path.to_lower().ends_with("hips"):
			if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				rot = i
			elif anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
				pos = i
	if rot < 0 or pos < 0:
		var names := []
		for i in mini(anim.get_track_count(), 6):
			names.append(String(anim.track_get_path(i)))
		print("CLIP\t%s\tNO HIPS %s" % [key, names])
		return
	var n := maxi(int((t1 - t0) * 30.0), 1)
	var p0: Vector3 = anim.position_track_interpolate(pos, t0)
	var prev_yaw := _yaw(anim.rotation_track_interpolate(rot, t0))
	var travel := 0.0
	var net := 0.0
	var rise := 0.0
	var drop := 0.0
	var fwd := 0.0
	for k in range(1, n + 1):
		var t := t0 + (t1 - t0) * k / n
		var y := _yaw(anim.rotation_track_interpolate(rot, t))
		var dy := wrapf(y - prev_yaw, -PI, PI)
		travel += absf(dy)
		net += dy
		prev_yaw = y
		var p: Vector3 = anim.position_track_interpolate(pos, t)
		rise = maxf(rise, p.y - p0.y)
		drop = minf(drop, p.y - p0.y)
		fwd = p.z - p0.z
	print("CLIP\t%s\t%s\t%.2f\t%.2f\t%.2f\t%.0f\t%.0f\t%.2f\t%.2f\t%.2f\t%s" % [key, file.get_file(), t0, t1, t1 - t0,
		rad_to_deg(travel), rad_to_deg(net), rise, drop, fwd, String(anim.track_get_path(pos))])


func _yaw(q: Quaternion) -> float:
	var f := Basis(q) * Vector3.FORWARD
	return atan2(f.x, -f.z)
