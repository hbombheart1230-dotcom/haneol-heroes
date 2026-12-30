extends GdUnitTestSuite
## 손에 든 것 (12-29): 여진 기마는 칼을 쥐고 베며 활은 등에, 여진 정예병의 깃대는 곧고 천만 흔들린다.

const Lib := preload("res://scripts/art/live3d/live3d_library.gd")


func _job(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))


func _level(job: Dictionary, key: String) -> Dictionary:
	return (job["anims"] + job.get("live_clips", [])).filter(func(a: Dictionary) -> bool: return a["key"] == key)[0]["live_level"]


## [모델, 재생기]: 게임과 같은 동작 묶음.
func _stand(d: Live3DHeroData) -> Array:
	var model: Node3D = auto_free((load(d.model_path) as PackedScene).instantiate())
	add_child(model)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = ap.get_path_to(model)
	ap.add_animation_library(&"", Lib.get_or_build(d, model, {}))
	return [model, ap, model.find_children("*", "Skeleton3D", true, false)[0]]


func test_rider_holds_a_sword_and_wears_the_bow() -> void:
	var d: Live3DHeroData = load("res://data/live3d/fg_rider.tres")
	var job := _job("fg_rider")
	var s := _stand(d)
	var held := {}
	for att: BoneAttachment3D in (s[0] as Node).find_children("*", "BoneAttachment3D", true, false):
		held[att.bone_name] = att.get_child(0).get_child(0).scene_file_path.get_file()
	assert_dict(held).is_equal({"RightHand": "saber_r.scn", "Spine01": "bow_l.scn"})
	var hide: Dictionary = (job["rigid"] as Array).filter(func(r: Dictionary) -> bool: return r.get("hide", false))[0]
	var mi := (s[0] as Node).find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.skin != null)[0] as MeshInstance3D
	var left := 0
	for v: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		left += int(RigidWeapon.inside(v, hide["boxes"]))
	assert_int(left).override_failure_message("손에 옛 활이 %d점 남음" % left).is_equal(0)


## 활은 등에 붙어 있다: 옆에서 꼬리처럼 뒤로 뻗지 않는다 (12-30, 전에는 0.67m 뒤까지). 서고 달리고 베는 내내.
func test_rider_bow_stays_on_the_back() -> void:
	var s := _stand(load("res://data/live3d/fg_rider.tres"))
	var att := (s[0] as Node).find_children("*", "BoneAttachment3D", true, false).filter(func(a: BoneAttachment3D) -> bool: return a.bone_name == "Spine01")[0] as BoneAttachment3D
	var mi := att.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var pts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ap: AnimationPlayer = s[1]
	var skel: Skeleton3D = s[2]
	var hold := att.global_transform.affine_inverse() * mi.global_transform
	for key: String in ["idle", "run", "l1_attack"]:
		var back := 0.0
		ap.play(key)
		for i in 12:
			ap.seek(ap.get_animation(key).length * i / 12.0, true)
			var x := (s[0] as Node3D).global_transform.affine_inverse() * skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Spine01")) * hold
			for p in pts:
				back = minf(back, (x * p).z)
		assert_float(back).override_failure_message("%s: 활이 %.2fm 뒤로 뻗음" % [key, -back]).is_greater(-0.4)


func test_rider_blade_points_ahead_when_it_lands() -> void:
	var d: Live3DHeroData = load("res://data/live3d/fg_rider.tres")
	var s := _stand(d)
	var clip := load(d.clip("l1_attack")["file"]) as Animation
	(s[1] as AnimationPlayer).get_animation_library(&"").add_animation(&"raw", clip)
	(s[1] as AnimationPlayer).play(&"raw")
	(s[1] as AnimationPlayer).seek(2.25, true)
	var dir: Vector3 = ClearClip.gun(s[0], s[2], _level(_job("fg_rider"), "l1_attack"))[1]
	assert_float(dir.z).override_failure_message("맞는 순간 칼끝 쪽 %s" % dir).is_greater(0.9)


func test_pole_is_one_bone_and_only_the_cloth_sways() -> void:
	var flag: Dictionary = _job("jurchen_elite")["flag"]
	for id: String in ["jurchen_elite", "jurchen_elite_captain"]:
		var d: Live3DHeroData = load("res://data/live3d/%s.tres" % id)
		assert_bool(d.upper_bones.has(flag["bone"])).is_true()
		var s := _stand(d)
		var mi := (s[0] as Node).find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
		var hand := RigidWeapon.bind_index(mi.skin, s[2], flag["on"])
		var cloth := RigidWeapon.bind_index(mi.skin, s[2], flag["bone"])
		var p: Array = flag["pole"]
		var bent := 0
		var free := 0
		for i in v.size():
			free += int(a[Mesh.ARRAY_BONES][i * per + 1] == cloth and a[Mesh.ARRAY_WEIGHTS][i * per + 1] > 0.5)
			if RigidWeapon.in_capsule(v[i], _v3(p[0]), _v3(p[1]), 0.03):
				bent += int(a[Mesh.ARRAY_BONES][i * per] != hand or a[Mesh.ARRAY_WEIGHTS][i * per] < 0.99)
		assert_int(bent).override_failure_message("%s: 깃대 %d점이 손뼈 밖에 묶임" % [id, bent]).is_equal(0)
		assert_int(free).is_greater(100)


func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## 서고 걷고 달릴 때 깃대는 위로 서고 천은 5도 넘게 흔들리며, 창끝·밑동이 3D 그림 칸 안에 있다.
func test_pole_stands_and_fits_the_cell() -> void:
	var d: Live3DHeroData = load("res://data/live3d/jurchen_elite_captain.tres")
	var cfg := _level(_job("jurchen_elite"), "idle")
	var s := _stand(d)
	var ap: AnimationPlayer = s[1]
	var skel: Skeleton3D = s[2]
	var eye := Transform3D(Basis.looking_at(d.cam_target - d.cam_pos, Vector3.UP), d.cam_pos).affine_inverse()
	for key: String in ["idle", "run", "walk", "attack", "l1_attack", "hit"]:
		ap.play(key)
		var far := 0.0
		var first := Quaternion.IDENTITY
		var most := 0.0
		for i in int(ap.get_animation(key).length / 0.1) + 1:
			ap.seek(i * 0.1, true)
			var q := skel.get_bone_pose_rotation(skel.find_bone("FlagCloth"))
			first = q if i == 0 else first
			most = maxf(most, first.angle_to(q))
			var g := ClearClip.gun(s[0], skel, cfg)
			if key in ["idle", "run", "walk"]:
				assert_float((g[1] as Vector3).y).override_failure_message("%s %.1f초: 깃대가 눕음 %s" % [key, i * 0.1, g[1]]).is_greater(0.6)
			for r in 16:
				for end: float in [g[2], g[3]]:
					var p: Vector3 = eye * (Basis(Vector3.UP, TAU * r / 16.0) * (g[0] + g[1] * end))
					far = maxf(far, maxf(absf(p.x), absf(p.y)))
		assert_float(far).override_failure_message("%s: 깃대 끝 %.2fm가 칸 밖" % [key, far]).is_less(d.ortho_size * d.room * 0.5)
		assert_float(most).override_failure_message("%s: 천이 %.0f도만 흔들림" % [key, rad_to_deg(most)]).is_greater(deg_to_rad(5.0))
