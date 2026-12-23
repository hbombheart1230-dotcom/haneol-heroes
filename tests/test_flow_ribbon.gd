extends GdUnitTestSuite
## 그림 없이 그리는 쓸기 (12-23): 바깥 끝 = 판정 끝, 길 = 판정 부채, 그려짐 → 머묾 → 삭음, 그림 파일을 안 쓴다.

const SODA := preload("res://data/vfx/flow/soda_sweep.tres")


func _fx(side: float = 1.0) -> FlowRibbonFx:
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	return FlowRibbonFx.cone(parent, SODA, Vector2(30, 40), Vector2.DOWN, 310.0, 140.0, side)


func test_mesh_is_the_hit_fan() -> void:
	var fx := _fx()
	for i in 21:
		var s := i / 20.0
		assert_float(fx.at(s, 1.0).length()).is_equal_approx(310.0, 0.01)
		assert_float(fx.at(s, 0.0).length()).is_greater(310.0 - SODA.thick_max - 0.01)
		assert_float(absf(rad_to_deg(fx.at(s, 1.0).angle()))).is_less_equal(70.01)
	assert_float(rad_to_deg(fx.at(0.0, 1.0).angle())).is_equal_approx(-70.0, 0.01)
	assert_float(rad_to_deg(_fx(-1.0).at(0.0, 1.0).angle())).is_equal_approx(70.0, 0.01)
	assert_bool(fx.z_as_relative).is_false()


func test_draws_then_holds_then_burns() -> void:
	assert_float(FlowRibbonFx.at_time(SODA, 0.0).x).is_greater(0.25)  # 맞는 칸에 이미 보인다
	assert_float(FlowRibbonFx.at_time(SODA, SODA.draw).x).is_equal(1.0)
	assert_float(FlowRibbonFx.at_time(SODA, SODA.draw + SODA.hold).y).is_equal(0.0)
	assert_float(FlowRibbonFx.at_time(SODA, SODA.life()).y).is_equal_approx(1.0, 0.001)
	assert_float(SODA.life()).is_between(0.7, 1.2)


func test_no_picture_file() -> void:
	for p in SODA.palette.get_property_list() + SODA.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert_str(String(p["class_name"])).is_not_equal("Texture2D")
	var names: Array = FlowRibbonFx.SHADER.get_shader_uniform_list().map(func(u: Dictionary) -> String: return String(u["name"]))
	assert_array(names).contains(["head", "burn", "flow", "noise_tex"])  # 읽히는 셰이더
	assert_object((_fx().material as ShaderMaterial).get_shader_parameter("noise_tex")).is_same(InkNoise.texture())  # 새 잡음을 안 만든다


func test_soda_sweep_uses_it() -> void:
	assert_object((load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet).element.cone_flow).is_same(SODA)


## 곧은 띠 (불길 바닥): 오래 머물고, 결은 끝까지 앞으로만 흐른다.
func test_strip_stays_and_flows_forward() -> void:
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	var d := load("res://data/vfx/flow/soda_floor.tres") as FlowRibbonData
	var fx := FlowRibbonFx.strip(parent, d, Vector2.ZERO, Vector2.RIGHT, 200.0, 4.0)
	assert_vector(fx.at(1.0, 0.5)).is_equal_approx(Vector2(200, 0), Vector2(0.01, 0.01))
	assert_float(FlowRibbonFx.at_time(d, 4.0, 4.0).y).is_equal(0.0)
	var last := -1.0
	for i in 48:
		fx._process(0.1)
		assert_float(fx._flow).is_greater(last)
		last = fx._flow
