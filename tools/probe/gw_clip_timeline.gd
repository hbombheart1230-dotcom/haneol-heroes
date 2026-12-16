extends SceneTree
## 동작 시간줄 (12-16): 0.05초마다 엉덩이 yaw(시작 대비)·높이·앞뒤, 오른팔 각속도(칼 휘두름 세기, 도/초). 칼 닿는 순간 찾기·구간 자르기용.
## godot --headless --path . -s res://tools/probe/gw_clip_timeline.gd -- <anim.res> [start] [end]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var anim := load(a[0] if a[0].begins_with("res://") else "res://" + a[0]) as Animation
	var t0 := float(a[1]) if a.size() > 1 else 0.0
	var t1 := float(a[2]) if a.size() > 2 else anim.length
	var hr := -1
	var hp := -1
	var arm := []
	for i in anim.get_track_count():
		var p := String(anim.track_get_path(i)).to_lower()
		var ty := anim.track_get_type(i)
		if p.ends_with("hips") and ty == Animation.TYPE_ROTATION_3D: hr = i
		if p.ends_with("hips") and ty == Animation.TYPE_POSITION_3D: hp = i
		if ty == Animation.TYPE_ROTATION_3D and (p.ends_with("rightarm") or p.ends_with("rightforearm") or p.ends_with("righthand") or p.ends_with("rightshoulder") or p.ends_with("spine02") or p.ends_with("spine01")):
			arm.append(i)
	var y0 := _yaw(anim.rotation_track_interpolate(hr, t0))
	var p0: Vector3 = anim.position_track_interpolate(hp, t0)
	var t := t0
	var dt := 0.05
	while t <= t1 + 0.0001:
		var sp := 0.0
		for i in arm:
			var q1: Quaternion = anim.rotation_track_interpolate(i, t)
			var q2: Quaternion = anim.rotation_track_interpolate(i, minf(t + dt, anim.length))
			sp += rad_to_deg(q1.angle_to(q2)) / dt
		var p: Vector3 = anim.position_track_interpolate(hp, t)
		var bar := "#".repeat(int(sp / 150.0))
		print("T %.2f yaw %5.0f h %6.1f fwd %6.1f arm %5.0f %s" % [t, rad_to_deg(wrapf(_yaw(anim.rotation_track_interpolate(hr, t)) - y0, -PI, PI)), p.y - p0.y, p.z - p0.z, sp, bar])
		t += dt
	quit()


func _yaw(q: Quaternion) -> float:
	var f := Basis(q) * Vector3.FORWARD
	return atan2(f.x, -f.z)
