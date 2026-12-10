extends SceneTree
## 3D 공격 동작의 칸 시각(times) 고르기: 가공 모델에 동작을 입혀 30fps로 손(무기 손) 빠르기를 재고
## 맞닿는 순간(가장 빠른 때), 꼭대기 버팀(그 앞 가장 느린 때), 끝(손이 다시 느려진 때)을 알려 준다.
## godot --headless --path . -s res://tools/live3d/strike_probe.gd -- <live3d 이름> <동작 .res>... [--hand=RightHand] [--dump]
## --dump: 0.1초마다 손 빠르기·높이 (구간을 눈으로 고를 때)
## 결과 줄: PROBE <동작> len=<초> strike=<초> apex=<초> settle=<초> times=[...]  (times는 예고 4칸 + 맞닿음 + 회복 2칸)

const FPS := 30.0


func _initialize() -> void:
	var hero := ""
	var hand := "RightHand"
	var dump := false
	var clips: Array = []
	for a in OS.get_cmdline_user_args():
		if a == "--dump":
			dump = true
		elif a.begins_with("--hand="):
			hand = a.substr(7)
		elif hero == "":
			hero = a
		else:
			clips.append(a)
	var model: Node = (load("res://assets/live3d/%s/model.scn" % hero) as PackedScene).instantiate()
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var path := String(model.get_path_to(sk))
	for c in clips:
		_probe(load(c) as Animation, String(c).get_file().get_basename(), sk, path, sk.find_bone(hand), dump)
	model.free()
	quit()


func _probe(anim: Animation, name: String, sk: Skeleton3D, path: String, hb: int, dump: bool) -> void:
	var n := maxi(ceili(anim.length * FPS), 2)
	var pos: Array = []
	for i in n + 1:
		pos.append(_hand_at(anim, path, sk, hb, minf(i / FPS, anim.length)))
	var speed: Array = [0.0]
	for i in range(1, pos.size()):
		speed.append(((pos[i] as Vector3) - (pos[i - 1] as Vector3)).length() * FPS)
	if dump:
		var line := ""
		for i in range(0, speed.size(), 3):
			line += "%.1f:%d/%.2f " % [i / FPS, roundi(speed[i]), (pos[i] as Vector3).y]
		print("DUMP ", name, " ", line)
	var s := 1
	for i in range(1, speed.size()):
		if speed[i] > speed[s]:
			s = i
	var apex := maxi(s - 1, 0)
	for i in range(maxi(s - roundi(0.8 * FPS), 0), s - 1):  # 맞닿기 0.8초 앞까지에서 가장 느린 때 = 치켜든 채 버팀
		if speed[i] < speed[apex]:
			apex = i
	var settle := mini(s + 1, speed.size() - 1)
	while settle < speed.size() - 1 and speed[settle] > speed[s] * 0.15:
		settle += 1
	var start := maxi(apex - roundi(0.5 * FPS), 0)
	var t := func(i: int) -> float: return snappedf(i / FPS, 0.01)
	var times := [t.call(start), t.call(roundi(lerpf(start, apex, 0.5))), t.call(apex), t.call(roundi(lerpf(apex, s, 0.6))), t.call(s),
		t.call(roundi(lerpf(s, settle, 0.5))), t.call(settle)]
	print("PROBE %s len=%.2f strike=%.2f apex=%.2f settle=%.2f peak=%.1fm/s times=%s" % [name, anim.length,
		t.call(s), t.call(apex), t.call(settle), speed[s], times])


static func _hand_at(anim: Animation, path: String, sk: Skeleton3D, hb: int, t: float) -> Vector3:
	var local: Array = []
	for b in sk.get_bone_count():
		local.append(sk.get_bone_rest(b))
	for i in anim.get_track_count():
		var p := String(anim.track_get_path(i))
		if not p.begins_with(path + ":"):
			continue
		var b := sk.find_bone(p.get_slice(":", 1))
		if b < 0:
			continue
		var xf: Transform3D = local[b]
		match anim.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				xf.basis = Basis(anim.rotation_track_interpolate(i, t))
			Animation.TYPE_POSITION_3D:
				xf.origin = anim.position_track_interpolate(i, t)
		local[b] = xf
	var g := Transform3D.IDENTITY
	var chain: Array = []
	var b := hb
	while b >= 0:
		chain.push_front(b)
		b = sk.get_bone_parent(b)
	for c in chain:
		g = g * (local[c] as Transform3D)
	return g.origin
