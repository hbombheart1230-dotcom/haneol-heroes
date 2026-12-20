extends GdUnitTestSuite
## 상태별 몸 재질 (12-20 사용자: 붙인 그림 말고 몸의 색·질감): 모용희 = 변신 뒤에만 얼음, 소다 = 늘 불타는 배.

const MUR := "res://data/live3d/yodong_murongxi.tres"
const SODA := "res://data/live3d/tsushima_pirate_chief.tres"


func _model(tex: Texture2D) -> Node3D:
	var model := Node3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1, 2, 1)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	box.material = m
	mi.mesh = box
	model.add_child(mi)
	add_child(auto_free(model))
	return model


func test_apply_keeps_the_painting_and_spans_the_body() -> void:
	var tex := PlaceholderTexture2D.new()
	var model := _model(tex)
	var d := Live3DHeroData.new()
	d.state_look = Live3DStateLookData.new()
	d.state_look.on_giant = true
	var m := Live3DStateLook.apply(model, d)
	assert_object(m).is_not_null()
	assert_object(m.get_shader_parameter("albedo_tex")).is_same(tex)  # 원래 그림이 비쳐 보이게 그대로 넘김
	assert_float(float(m.get_shader_parameter("y_min"))).is_equal_approx(-1.0, 0.001)
	assert_float(float(m.get_shader_parameter("y_max"))).is_equal_approx(1.0, 0.001)
	assert_float(float(m.get_shader_parameter("amount"))).is_equal(0.0)  # 변신 전엔 원래 몸
	Live3DStateLook.set_on(m, 0.5)
	assert_float(float(m.get_shader_parameter("reveal"))).is_equal(0.5)
	assert_float(float(m.get_shader_parameter("amount"))).is_equal(1.0)
	assert_object((model.get_child(0) as MeshInstance3D).material_override).is_same(m)


func test_no_look_no_override() -> void:
	var model := _model(PlaceholderTexture2D.new())
	assert_object(Live3DStateLook.apply(model, Live3DHeroData.new())).is_null()
	assert_object((model.get_child(0) as MeshInstance3D).material_override).is_null()


func test_murongxi_ice_only_after_transform() -> void:
	var l := (load(MUR) as Live3DHeroData).state_look
	assert_bool(l.on_giant).is_true()
	assert_float(l.tint_amount).is_less_equal(0.6)  # 원래 무늬가 비쳐 보이게
	# 하얀 청회색: 밝고 옅고 파랑 쪽 (순신 먹쪽빛 = 어둡고 짙음, 사임당 보라 = 빨강+파랑)
	assert_float(l.tint.v).is_greater(0.85)
	assert_float(l.tint.s).is_less(0.3)
	assert_float(l.tint.b).is_greater_equal(l.tint.g)
	assert_float(l.tint.g).is_greater_equal(l.tint.r)
	assert_float(l.rough).is_less(0.6)  # 얼음 광
	assert_float(l.rim_amount).is_greater(0.0)  # 차가운 테


func test_soda_burnt_ship_always_and_not_orange() -> void:
	var l := (load(SODA) as Live3DHeroData).state_look
	assert_bool(l.on_giant).is_false()  # 거인이 늘 상태
	assert_float(l.tint_amount).is_less(0.5)  # 붉은 망토 등 원래 색이 비쳐 보이게
	assert_float(l.grain_stretch.y).is_less(l.grain_stretch.x)  # 세로로 긴 나무결
	var c := l.crack_color  # 검붉은 잉걸 (주황·노랑 불은 시마즈 몫)
	assert_float(c.r).is_greater(c.g * 4.0)
	assert_float(c.v).is_less(0.75)
	assert_float(l.pulse_hz).is_greater(0.0)  # 숨 쉬듯


func test_giant_progress_is_zero_before_transform() -> void:
	assert_float(GiantForm.progress(null)).is_equal(0.0)


## 뼈대 메시 정점은 뼈대 단위(cm)로 들어온다 (12-20 촬영에서 몸 높이 ~100이 나와 재질이 꺼져 있던 것).
func test_skinned_span_uses_bones() -> void:
	var model := Node3D.new()
	var sk := Skeleton3D.new()
	sk.add_bone("Hips")
	sk.set_bone_rest(0, Transform3D(Basis(), Vector3(0, 100, 0)))
	sk.add_bone("Head")
	sk.set_bone_rest(1, Transform3D(Basis(), Vector3(0, 150, 0)))
	model.add_child(sk)
	add_child(auto_free(model))
	var span := Live3DStateLook.body_span(model)
	assert_float(span.x).is_equal(0.0)
	assert_float(span.y).is_equal_approx(162.0, 0.01)  # 150 + (150-0)·0.08
