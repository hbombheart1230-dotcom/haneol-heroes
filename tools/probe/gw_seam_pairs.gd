extends SceneTree
## 두 동작 자세 이음새 (광개토 동작 가 12-16): 인자 "a.res:t>b.res:t" 쌍마다 회전 트랙 평균 각도(도).
## a.res:t0-t1>b.res:t0-t1 처럼 구간을 주면 0.05초 칸으로 훑어 가장 작은 이음새를 찾는다 (끝 자세·시작 자세 고르기).
## godot --headless --path . -s res://tools/probe/gw_seam_pairs.gd -- <쌍> ...



func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var ab := String(arg).split(">")
		var a := _side(ab[0])
		var b := _side(ab[1])
		var best := [1e9, 0.0, 0.0]
		var ta: float = a[1]
		while ta <= float(a[2]) + 0.001:
			var tb: float = b[1]
			while tb <= float(b[2]) + 0.001:
				var d := _diff(a[0], ta, b[0], tb)
				if d < best[0]:
					best = [d, ta, tb]
				tb += 0.05
			ta += 0.05
		print("SEAM %5.1f°  %s @%.2f → %s @%.2f" % [best[0], ab[0].get_file(), best[1], ab[1].get_file(), best[2]])
	quit()


func _side(s: String) -> Array:
	var p := s.rsplit(":", true, 1)
	var anim := load(p[0] if p[0].begins_with("res://") else "res://" + p[0]) as Animation
	var r := p[1].split("-")
	return [anim, float(r[0]), float(r[r.size() - 1])]


func _diff(a: Animation, ta: float, b: Animation, tb: float) -> float:
	var sum := 0.0
	var n := 0
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var j := b.find_track(a.track_get_path(i), Animation.TYPE_ROTATION_3D)
		if j < 0:
			continue
		sum += rad_to_deg((a.rotation_track_interpolate(i, ta) as Quaternion).angle_to(b.rotation_track_interpolate(j, tb)))
		n += 1
	return sum / maxi(n, 1)
