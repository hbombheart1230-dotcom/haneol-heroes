extends GdUnitTestSuite
## 소다 '불타는 배 거인' (12-20 메인 '진행해'): 등 배 조각 = 3D 뼈에 붙인 그림 판 (Live3DAttach), 잉걸 금 = 뼈를 따라가는 2D 붓 (EmberCracks).

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA_3D := "res://data/live3d/tsushima_pirate_chief.tres"
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func test_soda_data_has_wreck_and_embers() -> void:
	var l := load(SODA_3D) as Live3DHeroData
	assert_int(l.attachments.size()).is_equal(1)
	var a := l.attachments[0]
	assert_object(a.texture).is_not_null()
	assert_str(a.bone).is_equal("Spine02")
	assert_bool(a.face_camera_y).is_true()  # 몸이 돌아도 납작한 옆면이 되지 않게
	var c := l.ember_cracks
	assert_object(c).is_not_null()
	assert_int(c.bones.size()).is_equal(c.offsets.size())
	assert_float(c.core_color.r).is_greater(c.core_color.g * 2.5)  # 검붉은 잉걸 (주황·노랑 불꽃은 시마즈 몫)


func test_attach_puts_a_sprite_on_the_bone() -> void:
	var model := Node3D.new()
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	skel.add_bone("Spine02")
	model.add_child(skel)
	add_child(auto_free(model))
	var d := Live3DHeroData.new()
	d.skeleton_path = "Skeleton3D"
	var a := Live3DAttachData.new()
	a.texture = PlaceholderTexture2D.new()
	(a.texture as PlaceholderTexture2D).size = Vector2(100, 200)
	a.height = 2.0
	d.attachments = [a] as Array[Live3DAttachData]
	assert_int(Live3DAttach.apply(model, d)).is_equal(1)
	var ba := skel.get_child(0) as BoneAttachment3D
	assert_str(ba.bone_name).is_equal("Spine02")
	var s := ba.get_child(0) as Sprite3D
	assert_float(s.pixel_size * 200.0).is_equal_approx(2.0, 0.001)
	var miss := Live3DAttachData.new()
	miss.bone = "NoSuchBone"
	miss.texture = a.texture
	d.attachments = [miss] as Array[Live3DAttachData]
	assert_int(Live3DAttach.apply(model, d)).is_equal(0)  # 없는 뼈는 건너뜀


func test_crack_path_is_fixed_per_index() -> void:
	assert_float(EmberCracks.path_angle(3, 1)).is_equal(EmberCracks.path_angle(3, 1))
	assert_float(EmberCracks.path_angle(3, 0)).is_not_equal(EmberCracks.path_angle(4, 0))
	assert_object(EmberCracks.attach(null, null, null)).is_null()
	for i in 12:  # 아래로 늘어진 획 없음 (핏자국처럼 읽힘, 12-20)
		for j in 3:
			var d := Vector2.from_angle(EmberCracks.path_angle(i, j))
			assert_float(absf(d.y)).is_less(sin(EmberCracks.MAX_TILT) + 0.001)


func test_live_soda_gets_embers() -> void:
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(SODA)
	add_child(auto_free(e))
	ProjectSettings.set_setting(Switch.SETTING, was)
	if not e.has_meta(&"live3d_rig"):
		return  # 3D 모델이 없는 판 (모델 파일은 PC에만 있을 수 있음)
	assert_bool(e.has_meta(EmberCracks.META)).is_true()


## 모용희 얼음 거인 (12-20): 변신 뒤에만 붙는 판은 처음 숨고, 커지는 동안 제 차례에 바닥에서부터 돋는다.
func test_reveal_pieces_grow_only_after_transform() -> void:
	assert_float(Live3DAttach.grow(0.0, 0.0)).is_equal(0.0)
	assert_float(Live3DAttach.grow(0.2, 0.3)).is_equal(0.0)  # 아직 제 차례 전
	assert_float(Live3DAttach.grow(1.0, 0.3)).is_equal_approx(1.0, 0.001)
	assert_float(Live3DAttach.grow(0.3 + Live3DAttach.REVEAL_SPAN * 0.8, 0.3)).is_greater(1.0)  # 살짝 넘침
	var model := Node3D.new()
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	skel.add_bone("LeftShoulder")
	model.add_child(skel)
	add_child(auto_free(model))
	var d := Live3DHeroData.new()
	d.skeleton_path = "Skeleton3D"
	var a := Live3DAttachData.new()
	a.bone = "LeftShoulder"
	a.texture = PlaceholderTexture2D.new()
	(a.texture as PlaceholderTexture2D).size = Vector2(64, 64)
	a.reveal_on_giant = true
	d.attachments = [a] as Array[Live3DAttachData]
	assert_int(Live3DAttach.apply(model, d)).is_equal(1)
	var base := skel.get_child(0).get_child(0) as Node3D
	assert_bool(base.visible).is_false()  # 변신 전엔 숨김
	Live3DAttach.set_reveal(model, 1.0)
	assert_bool(base.visible).is_true()
	assert_float(base.scale.x).is_equal_approx(1.0, 0.001)
	Live3DAttach.set_reveal(model, 0.0)  # 다시 쓰는 화면 (변신 전 적에게)
	assert_bool(base.visible).is_false()
	assert_float((base.get_child(0) as Sprite3D).offset.y).is_equal(32.0)  # 바닥 = 받침 자리


func test_murongxi_ice_giant_data() -> void:
	var l := load("res://data/live3d/yodong_murongxi.tres") as Live3DHeroData
	assert_int(l.attachments.size()).is_greater_equal(3)  # 어깨 둘 + 등
	for a in l.attachments:
		assert_bool(a.reveal_on_giant).is_true()  # 변신 뒤에만
		assert_float(a.reveal_at + Live3DAttach.REVEAL_SPAN).is_less_equal(1.0)  # 다 커질 때 다 돋음
	var c := l.ember_cracks
	assert_bool(c.reveal_on_giant).is_true()
	assert_str(c.breath_bone).is_not_empty()
	# 차가운 하얀 청회색: 파랑 ≥ 빨강, 밝고 옅음 (순신 먹쪽빛·사임당 보라와 다름)
	assert_float(c.core_color.b).is_greater_equal(c.core_color.r)
	assert_float(c.core_color.v).is_greater(0.8)
	assert_float(c.core_color.s).is_less(0.35)
	assert_float(c.core_color.r).is_greater_equal(c.core_color.b - 0.2)  # 보라 아님 (빨강+파랑 > 초록 피함)
	assert_float(c.core_color.g).is_greater_equal(c.core_color.r)


func test_giant_progress_is_zero_before_transform() -> void:
	assert_float(GiantForm.progress(null)).is_equal(0.0)
