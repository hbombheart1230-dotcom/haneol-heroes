extends GdUnitTestSuite
## 총병 중장 둘 (12-29): 맞고·날아가고·쓰러지고·죽을 때 손에 묶인 총이 제 몸이나 바닥을 뚫지 않는다 (0.1초마다, 4cm까지).

const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
const JOBS := {"waegun_gunner_captain": "waegun_gunner", "my_gun_leader": "my_gun_leader"}


func test_gun_stays_out_of_the_body() -> void:
	for id: String in JOBS:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % JOBS[id]))
		var cfg: Dictionary = (job["anims"] as Array).filter(func(a: Dictionary) -> bool: return a.has("live_clear"))[0]["live_clear"]
		var d: Live3DHeroData = load("res://data/live3d/%s.tres" % id)
		var model: Node3D = auto_free((load(d.model_path) as PackedScene).instantiate())
		add_child(model)
		var lib := Lib.get_or_build(d, model, {})
		var ap := AnimationPlayer.new()
		model.add_child(ap)
		ap.root_node = ap.get_path_to(model)
		ap.add_animation_library(&"", lib)
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for key: String in ["hit", "fly", "down", "death"]:
			var deep := 0.0
			var length := lib.get_animation(key).length
			ap.play(key)
			for i in int(length / 0.1) + 1:
				ap.seek(minf(i * 0.1, length), true)
				var g := ClearClip.gun(model, skel, cfg)
				deep = maxf(deep, ClearClip.depth(g[0], g[1], g[2], g[3], ClearClip.body(skel)))
			assert_float(deep).override_failure_message("%s %s: 총이 몸·바닥 속으로 %.0fmm" % [id, key, deep * 1000.0]).is_less(0.04)


## 쏠 때 앞으로 뻗은 총구가 3D 그림 칸에서 잘리지 않는다 (열여섯 방향, 넓힌 칸 room 안).
func test_muzzle_fits_the_cell() -> void:
	for id: String in JOBS:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % JOBS[id]))
		var cfg: Dictionary = (job["anims"] as Array).filter(func(a: Dictionary) -> bool: return a.has("live_clear"))[0]["live_clear"]
		var d: Live3DHeroData = load("res://data/live3d/%s.tres" % id)
		assert_float(d.room).is_equal_approx(float(job["live3d_room"]), 0.001)
		var pivot: Node3D = auto_free(Node3D.new())
		add_child(pivot)
		var model := (load(d.model_path) as PackedScene).instantiate() as Node3D
		pivot.add_child(model)
		var lib := Lib.get_or_build(d, model, {})
		var ap := AnimationPlayer.new()
		model.add_child(ap)
		ap.root_node = ap.get_path_to(model)
		ap.add_animation_library(&"", lib)
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var eye := Transform3D(Basis.looking_at(d.cam_target - d.cam_pos, Vector3.UP), d.cam_pos).affine_inverse()
		var far := 0.0
		for key: String in ["attack", "l1_attack"]:
			ap.play(key)
			for i in int(lib.get_animation(key).length / 0.1) + 1:
				ap.seek(i * 0.1, true)
				for r in 16:
					pivot.rotation.y = TAU * r / 16.0
					var g := ClearClip.gun(model, skel, cfg)
					var p: Vector3 = eye * (g[0] + g[1] * g[3])
					far = maxf(far, maxf(absf(p.x), absf(p.y)))
		assert_float(far).override_failure_message("%s: 총구 %.2fm가 칸 밖" % [id, far]).is_less(d.ortho_size * d.room * 0.5)
