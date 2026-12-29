extends GdUnitTestSuite
## 12-29 명량 쌍칼 검객: 보이는 주먹·칼자루가 허리뼈에 100%, 허리 천이 손뼈에 묶여 팔을 들면 갑옷이 부채꼴로 늘어나던 것 (ArmRebind).

const MODELS := ["myeong_shadow", "noryang_shimazu", "noryang_ironclad", "yodong_horn", "noryang_ninja", "four_garrisons_chief"]
const Check := preload("res://tools/live3d/arm_bind_check.gd")


func _mesh(id: String = "myeong_shadow") -> MeshInstance3D:
	var model: Node = auto_free((load("res://assets/live3d/%s/model.scn" % id) as PackedScene).instantiate())
	assert_bool(model.has_meta(ArmRebind.DONE)).is_true()
	return model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


## 꼭짓점마다 가장 무거운 묶음의 갈래 (Check.LEFT·RIGHT·BODY·LEG·OTHER).
func _kinds(mi: MeshInstance3D) -> PackedInt32Array:
	var skel := mi.get_node(mi.skeleton) as Skeleton3D
	var a := mi.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / n
	var of := PackedInt32Array()
	for i in mi.skin.get_bind_count():
		of.append(Check.kind(skel, skel.find_bone(String(mi.skin.get_bind_name(i)))))
	var out := PackedInt32Array()
	for i in n:
		var best := i * per
		for j in range(i * per, i * per + per):
			if w[j] > w[best]:
				best = j
		out.append(of[bones[best]])
	return out


func test_fists_and_swords_follow_the_hand_bones() -> void:
	for id: String in MODELS:
		var mi := _mesh(id)
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var kinds := _kinds(mi)
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % id))
		for arm: Dictionary in job["arm_rebind"]["arms"]:
			if arm.has("bones"):  # 다리
				continue
			var want: int = Check.LEFT if arm["side"] == "Left" else Check.RIGHT
			var right := 0
			var all := 0
			for i in v.size():
				if RigidWeapon.inside(v[i], arm["hand"]):
					all += 1
					right += 1 if kinds[i] == want else 0
			assert_int(all).is_greater(100)
			assert_float(float(right) / all).override_failure_message("%s %s" % [id, arm["side"]]).is_greater(0.9)  # 나머지 = 몸 쪽 구멍을 메운 복사


func test_no_triangle_stretches_from_an_arm_to_the_hips_or_legs() -> void:
	for id: String in MODELS:
		var mi := _mesh(id)
		var kinds := _kinds(mi)
		var idx: PackedInt32Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		var bad := 0
		for t in range(0, idx.size() - 2, 3):
			var arm := false
			var low := false
			for k in 3:
				var g := kinds[idx[t + k]]
				arm = arm or g == Check.LEFT or g == Check.RIGHT
				low = low or g == Check.BODY or g == Check.LEG
			bad += 1 if arm and low else 0
		assert_int(bad).is_equal(0)


func test_applying_twice_changes_nothing() -> void:
	var model: Node = auto_free((load("res://assets/live3d/myeong_shadow/model.scn") as PackedScene).instantiate())
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var before := mi.mesh
	assert_int(int(ArmRebind.apply(model, {"arms": []})["arm"])).is_equal(0)
	assert_object(mi.mesh).is_same(before)


## 치켜든 칼이 칸 위에서 잘리지 않게 칸만 넓게 (화면에 그리는 크기 = 칸 px / 카메라 폭은 그대로).
func test_wider_cell_keeps_the_drawn_size() -> void:
	var d := load("res://data/live3d/myeong_shadow.tres") as Live3DHeroData
	assert_float(d.room).is_greater(1.5)
	var rig: Node = auto_free(load("res://scripts/art/live3d/live3d_rig.gd").new())
	add_child(rig)
	rig.setup(d, {})
	var per_m := d.frame * d.render_scale / d.ortho_size
	assert_float(rig.viewport.size.x / rig._cam.size).is_equal_approx(per_m, 0.5)
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * d.room))
	rig.widen(1.0)  # 다시 쓸 때도 늘 넓은 칸
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * d.room))
	rig.widen(2.0)
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * 2.0))


## 36에서 칼을 손에 쥐인 적들: 공격 때 칼끝·등불이 칸에서 잘리던 만큼만 넓힌다 (진짜 3D 리그로 그려 잰 값 + 테두리 여유).
func test_raised_blades_fit_the_cell() -> void:
	for pair: Array in [["my_ronin_elite", 1.8], ["tsushima_ronin", 1.22], ["noryang_ninja", 1.44], ["noryang_lantern", 1.33], ["ny_twin_blade", 1.55], ["myeong_shadow", 1.6], ["ny_ironclad_elite", 1.33], ["yodong_horn", 1.3], ["four_garrisons_chief", 1.33]]:
		var d := load("res://data/live3d/%s.tres" % pair[0]) as Live3DHeroData
		assert_float(d.room).override_failure_message(pair[0]).is_between(pair[1], float(pair[1]) + 0.1)


## 쌍칼 (12-29): 오른칼을 그대로 복사해 왼손뼈에. 같은 그물·같은 재질, 뺀 것은 빈 자루와 허리에 찬 칼.
func test_twin_blade_holds_a_sword_in_each_hand() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/myeong_shadow.json"))
	var cfg: Dictionary = job["blade_twin"]
	var mi := _mesh()
	assert_int(mi.mesh.get_surface_count()).is_equal(1)
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var kinds := _kinds(mi)
	var move := BladeTwin.frame(cfg["dst"]) * BladeTwin.frame(cfg["src"]).affine_inverse()
	var spots := {}
	for i in v.size():
		if kinds[i] == Check.LEFT:
			spots[v[i].snappedf(0.001)] = true
	var blade := 0
	var twin := 0
	for i in v.size():
		if kinds[i] == Check.RIGHT and RigidWeapon.inside(v[i], cfg["blade"]):
			blade += 1
			twin += 1 if spots.has((move * v[i]).snappedf(0.001)) else 0
	assert_int(blade).is_greater(200)
	assert_float(float(twin) / blade).is_greater(0.9)


## 칸을 넓혀도 머리 위 체력 막대·방패는 제자리 (그림 칸 높이로 키를 재는 곳은 room으로 나눈다, 12-29).
func test_wider_cell_keeps_the_head_line() -> void:
	var g := GuardIconData.get_default()
	var e: Enemy = auto_free(Enemy.new())
	var s := AnimatedSprite2D.new()
	e.add_child(s)
	e.sprite = s
	s.sprite_frames = _cell(100)
	var was := GuardIcon.head_top(e, g)
	assert_float(was).is_less(0.0)
	s.sprite_frames = _cell(150)
	assert_float(GuardIcon.head_top(e, g)).is_less(was)
	e.set_meta(EnemySprite.ROOM, 1.5)
	assert_float(GuardIcon.head_top(e, g)).is_equal_approx(was, 0.01)


func _cell(px: int) -> SpriteFrames:
	var f := SpriteFrames.new()
	f.add_frame(&"default", ImageTexture.create_from_image(Image.create(px, px, false, Image.FORMAT_RGBA8)))
	return f


## 불칼 (시마즈): 칼끝 붓 띠의 자리가 손뼈에 묶인 진짜 칼끝에 있다. 칼 묶임이 바뀌면 함께 옮겨야 한다.
func test_shimazu_fire_trail_sits_on_the_blade_tip() -> void:
	var c: Dictionary = (load(BladeTrailFx.PATH) as BladeTrailData).enemies["noryang_shimazu"]
	var mi := _mesh("noryang_shimazu")
	var skel := mi.get_node(mi.skeleton) as Skeleton3D
	var bone := RigidWeapon.bind_index(mi.skin, skel, c["bone"])
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
	var far := Vector3.ZERO
	for i in v.size():
		if a[Mesh.ARRAY_BONES][i * per] == bone and a[Mesh.ARRAY_WEIGHTS][i * per] > 0.9:
			var p := mi.skin.get_bind_pose(bone) * v[i]
			far = p if p.length() > far.length() else far
	assert_float(far.distance_to(c["tip"])).is_less(0.01)


## 철갑병 오른팔 뼈는 보이는 팔의 두 배였다: 줄인 뼈가 저장된 모델에 남아 있고, 묶는 자세와 어긋나지 않는다.
func test_ironclad_arm_bones_match_the_visible_arm() -> void:
	var mi := _mesh("noryang_ironclad")
	var skel := mi.get_node(mi.skeleton) as Skeleton3D
	for pair: Array in [["RightForeArm", 0.235], ["RightHand", 0.215]]:
		var i := skel.find_bone(pair[0])
		assert_float(skel.get_bone_rest(i).origin.length()).is_equal_approx(pair[1], 0.005)
		assert_float(skel.get_bone_pose_position(i).length()).is_equal_approx(pair[1], 0.005)


## 대장이 가장 크게 치켜든 틀도 칸 안에 (37, tools/live3d/room_probe.gd로 잰 값 + 테두리 여유. 1.4가 윗값: 갈로한·갈다합의 맞는 틀·둘째 치기만 끝이 조금 나간다).
func test_raised_boss_weapons_fit_the_cell() -> void:
	for pair: Array in [["yodong_murongxi", 1.03], ["silla_relief_chief", 1.34], ["waegun_commander", 1.36], ["myeongnyang_kurushima", 1.27], ["mukpodo_squirrel", 1.29], ["boss_general", 1.36], ["gu_khitan_chief", 1.36], ["jurchen_chieftain", 1.36], ["chochungdo2_mantis", 1.03], ["cc_frog", 1.03], ["noryang_shimazu", 1.15]]:
		var d := load("res://data/live3d/%s.tres" % pair[0]) as Live3DHeroData
		assert_float(d.room).override_failure_message(pair[0]).is_between(pair[1], minf(float(pair[1]) + 0.06, 1.4))


## 칸을 넓혀도 겹침 셈(가려진 영웅·발밑 테두리)의 사각형은 그대로 (독립 검토 12-29: 빈 여백이 겹침으로 세였다).
func test_wider_cell_does_not_grow_the_overlap_boxes() -> void:
	var e: Enemy = auto_free(Enemy.new())
	var s := AnimatedSprite2D.new()
	s.sprite_frames = SpriteFrames.new()
	e.sprite = s  # 적은 나무에 넣지 않는다 (그림 사각형만 본다)
	add_child(auto_free(s))
	var boxes: Array[Rect2] = []
	for room: float in [1.0, 1.4]:
		s.sprite_frames.clear(&"default")
		s.sprite_frames.add_frame(&"default", ImageTexture.create_from_image(Image.create(roundi(100 * room), roundi(100 * room), false, Image.FORMAT_RGBA8)))
		s.animation = &"default"
		s.offset = Vector2(0, -30)
		e.set_meta(EnemySprite.ROOM, room)
		boxes.append(HeroOcclusion.foe_rect(e))
		boxes.append(HeroOverlap.picture_rect(s, room))
	assert_bool(boxes[0].is_equal_approx(boxes[2])).is_true()
	assert_bool(boxes[1].is_equal_approx(boxes[3])).is_true()
	assert_float(boxes[2].size.x).is_equal_approx(100.0, 0.5)
