extends GdUnitTestSuite
## 소다 '불타는 배 거인' (12-20 메인 '진행해'): 등 배 조각 = 3D 뼈에 붙인 그림 판 (Live3DAttach), 잉걸 금 = 뼈를 따라가는 2D 붓 (EmberCracks).

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA_3D := "res://data/live3d/tsushima_pirate_chief.tres"
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func test_soda_data_has_embers_and_body_keg() -> void:
	var l := load(SODA_3D) as Live3DHeroData
	assert_int(l.attachments.size()).is_equal(1)  # 배 조각 대신 화약통 하나 (12-22 '둥둥 떠다녀' → 뼈에 붙음)
	var fd := load("res://tests/data/soda_fuse.tres") as FuseBlastData
	assert_object(l.attachments[0].texture).is_same(fd.keg_art)  # FuseArt가 이 그림으로 통 판을 찾는다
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
	e.data = load("res://tests/test_fuse_blast.gd").fused()
	add_child(auto_free(e))
	ProjectSettings.set_setting(Switch.SETTING, was)
	if not e.has_meta(&"live3d_rig"):
		return  # 3D 모델이 없는 판 (모델 파일은 PC에만 있을 수 있음)
	assert_bool(e.has_meta(EmberCracks.META)).is_true()
	assert_bool(e.has_meta(FuseArt.META)).is_true()  # 도화선 그림 (광폭 전에도 붙어 있음)
	var rig: Node = e.get_meta(&"live3d_rig")
	assert_object(FuseArt.find_keg(rig, FuseBlast.data_of(e).keg_art)).is_not_null()  # 통은 뼈에 붙은 3D 판
	var back := e.get_node_or_null("FuseArtBack")
	assert_object(back).is_not_null()  # 도는 통 뒤 반 바퀴 칸
	assert_int(back.get_index()).is_less(e.sprite.get_index())  # 몸 그림보다 먼저 = 몸에 가려짐 (12-22)
