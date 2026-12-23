extends SceneTree
## 부채꼴 공격마다 칼 든 손이 맞닿는 순간 어느 쪽으로 가는지 잰다 (12-23, EnemyAttackData.sweep_side를 정할 때).
## 적이 화면 아래를 볼 때 손이 화면 오른쪽(= 적의 왼쪽)으로 가면 -1, 왼쪽(= 적의 오른쪽)으로 가면 1 (sweep_side와 같은 약속).
## godot --headless --path . -s res://tools/live3d/sweep_side_probe.gd -- <live3d id>...

const Probe := preload("res://tools/live3d/strike_probe.gd")
const SPAN := 0.2  # 넓게: 0.1이면 앞으로 뻗는 칸만 잡혀 가로 몫이 0으로 나오는 동작이 있다 (3연 베기 첫 타)


func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		var model: Node = (load(d.model_path) as PackedScene).instantiate()
		var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var path := String(model.get_path_to(sk))
		var xf := Transform3D.IDENTITY
		var n: Node = sk
		while n != model and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for c in d.clips:
			var times: Array = c.get("times", [])
			var file := String(c.get("file", ""))
			if times.is_empty() or not file.ends_with(".res"):
				continue
			var s := int(c.get("strike_i", 4 if times.size() >= 6 else times.size() - 2))
			var t := float(times[s])
			var anim := load(file) as Animation
			var line := "SWEEP %s %s strike %.2f" % [id, c["key"], t]
			for hand in ["RightHand", "LeftHand"]:
				var hb := sk.find_bone(hand)
				if hb < 0:
					continue
				var a: Vector3 = xf * Probe._hand_at(anim, path, sk, hb, maxf(t - SPAN, 0.0))
				var b: Vector3 = xf * Probe._hand_at(anim, path, sk, hb, minf(t + SPAN * 0.5, anim.length))
				var m := (b - a) / 1.0
				line += " | %s dx %.2f dy %.2f dz %.2f side %d" % [hand, m.x, m.y, m.z, -int(signf(m.x)) if absf(m.x) > 0.12 else 0]
			print(line)
		model.free()
	quit()
