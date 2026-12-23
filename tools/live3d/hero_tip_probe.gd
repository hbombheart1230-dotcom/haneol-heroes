extends SceneTree
## 영웅 평타·4타 동작에서 칼끝(손 + 손이 가리키는 쪽으로 REACH m)이 맞닿는 때 앞뒤로 어느 쪽으로 지나가는지 (12-23, BasicAttackData.step_blows).
## godot --headless --path . -s res://tools/live3d/hero_tip_probe.gd -- <영웅 id>...

const Probe := preload("res://tools/live3d/strike_probe.gd")
const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const PV3D := preload("res://scripts/player/player_view_3d.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	for id in OS.get_cmdline_user_args():
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		var sheet := (load("res://data/heroes/%s.tres" % id) as HeroData).sprite_sheet
		var secs := PV3D.durations(sheet)
		var r: Node = Rig.new()
		root.add_child(r)
		r.setup(d, secs)
		var hd: Dictionary = (load("res://data/vfx/blade_trail.tres").get("heroes") as Dictionary).get(id, {}) if ResourceLoader.exists("res://data/vfx/blade_trail.tres") else {}
		var off: Vector3 = hd.get("tip", Vector3.ZERO)
		var sk := r.pivot.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for key in ["attack", "attack2", "attack3", "cast_tap", "cast_dash", "cast_counter", "throw"]:
			if not r.has_anim(key) or not sheet.has_anim(key):
				continue
			var hit: float = sheet.strike_frame(key) / maxf(sheet.fps[sheet.anim_names.find(key)], 1.0)
			var line := "TIP %s %s hit %.2f/%.2f:" % [id, key, hit, float(secs.get(key, 0.0))]
			for dt in [-0.16, -0.12, -0.08, -0.04, 0.0, 0.04, 0.08]:
				r.play_body(key, true, clampf(hit + dt, 0.0, float(secs[key])), 0.0)
				for i in 2:
					await process_frame
				var hand := sk.find_bone("RightHand")
				var arm := sk.find_bone("RightForeArm")
				var h: Vector3 = (sk.global_transform * sk.get_bone_global_pose(hand)).origin
				var e: Vector3 = (sk.global_transform * sk.get_bone_global_pose(arm)).origin
				var tip := h + (h - e).normalized() * 0.8
				if off != Vector3.ZERO:  # 칼끝 띠와 같은 칼끝 (BladeTrailData)
					tip = (sk.global_transform * sk.get_bone_global_pose(hand)) * off
				line += " %.2f(%.2f,%.2f,%.2f)" % [dt, tip.x, tip.y, tip.z]
			print(line)
		r.queue_free()
	quit()
