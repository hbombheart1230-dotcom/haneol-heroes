extends SceneTree
## 광개토 평타 동작 이음새 (12-16 진단): 원본 동작의 두 시각 사이 자세 차이 (회전 트랙 평균 각도, 도).
## godot --headless --path . -s res://tools/probe/gw_pose_seams.gd

const SPIN := "res://assets/live3d/gwanggaeto/anims/doublebladespin.res"
const IDLE := "res://assets/live3d/gwanggaeto/anims/idle.res"
const LEAP := "res://assets/live3d/gwanggaeto/anims/web_runandleap.res"


func _initialize() -> void:
	var spin := load(SPIN) as Animation
	var idle := load(IDLE) as Animation
	var leap := load(LEAP) as Animation
	var pairs := [
		["attack 끝(0.80) → attack2 처음(0.75)  [예전 1→2]", spin, 0.80, spin, 0.75],
		["attack2 끝(1.55) → attack3 처음(3.85) [2→3, 둘 다]", spin, 1.55, spin, 3.85],
		["착지 attack3 끝(4.90) → attack 처음(0.00) [예전 마무리→1타]", spin, 4.90, spin, 0.0],
		["착지 attack3 끝(4.90) → attack2 처음(0.75) [지금 마무리→2타]", spin, 4.90, spin, 0.75],
		["대기 → attack 처음(0.00) [예전 첫 타]", idle, 0.0, spin, 0.0],
		["대기 → attack2 처음(0.75) [지금 첫 타]", idle, 0.0, spin, 0.75],
		["attack3 강타 끝(4.90) → 뜀 처음(0.49) [3타→마무리]", spin, 4.90, leap, 0.49],
		["attack3 중간(4.30) → 뜀 처음(0.49) [3타 잘린 자리→마무리]", spin, 4.30, leap, 0.49],
	]
	for p in pairs:
		print("SEAM %6.1f°  %s" % [_diff(p[1], p[2], p[3], p[4]), p[0]])
	# 동작 안의 움직임 크기 (기준): attack2 처음→끝, attack 처음→끝
	print("SEAM %6.1f°  (기준) attack 처음→끝 0.00→0.80" % _diff(spin, 0.0, spin, 0.8))
	print("SEAM %6.1f°  (기준) attack2 처음→끝 0.75→1.55" % _diff(spin, 0.75, spin, 1.55))
	print("SEAM %6.1f°  (기준) attack3 처음→끝 3.85→4.90" % _diff(spin, 3.85, spin, 4.9))
	quit()


## 두 자세의 회전 트랙 평균 각도 차이 (같은 뼈 경로끼리).
func _diff(a: Animation, ta: float, b: Animation, tb: float) -> float:
	var sum := 0.0
	var n := 0
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var path := a.track_get_path(i)
		var j := b.find_track(path, Animation.TYPE_ROTATION_3D)
		if j < 0:
			continue
		var qa: Quaternion = a.rotation_track_interpolate(i, ta)
		var qb: Quaternion = b.rotation_track_interpolate(j, tb)
		sum += rad_to_deg(qa.angle_to(qb))
		n += 1
	return sum / maxi(n, 1)
