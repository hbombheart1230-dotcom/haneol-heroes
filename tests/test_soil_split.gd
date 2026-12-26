extends GdUnitTestSuite
## 땅에 박힘 갈래는 따로 둔 셰이더에만 있다 (enemy_live에 같이 두면 S20 큰 3D 적 +10ms, 12-26 이분).


func test_plain_live_shader_has_no_soil_uniform() -> void:
	var uniforms := DeepSealFx.LIVE.get_shader_uniform_list()
	var names: Array = uniforms.map(func(u: Dictionary) -> String: return u["name"])
	assert_bool(names.has("soil_cut")).is_false()
	assert_bool(names.has("water_uv")).is_true()
	var soil: Array = DeepSealFx.LIVE_SOIL.get_shader_uniform_list().map(func(u: Dictionary) -> String: return u["name"])
	assert_bool(soil.has("soil_cut")).is_true()
	assert_bool(soil.has("water_uv")).is_true()


func test_soil_swaps_shader_and_keeps_values() -> void:
	var m := ShaderMaterial.new()
	m.shader = DeepSealFx.LIVE
	m.set_shader_parameter(&"water_uv", 0.7)
	DeepSealFx._soil(m, 0.5)
	assert_object(m.shader).is_same(DeepSealFx.LIVE_SOIL)
	assert_float(float(m.get_shader_parameter(&"water_uv"))).is_equal(0.7)
	assert_float(float(m.get_shader_parameter(&"soil_cut"))).is_equal(0.5)
	DeepSealFx._soil(m, 0.0)
	assert_object(m.shader).is_same(DeepSealFx.LIVE)
	assert_float(float(m.get_shader_parameter(&"water_uv"))).is_equal(0.7)


func test_other_materials_keep_their_shader() -> void:
	var m := ShaderMaterial.new()
	var other := Shader.new()
	other.code = "shader_type canvas_item;\nvoid fragment() {}\n"
	m.shader = other
	DeepSealFx._soil(m, 0.5)
	assert_object(m.shader).is_same(other)


func test_both_shaders_include_the_one_body() -> void:
	for p: String in ["res://shaders/enemy_live.gdshader", "res://shaders/enemy_live_soil.gdshader"]:
		assert_bool(FileAccess.get_file_as_string(p).contains("#include \"res://shaders/enemy_live_body.gdshaderinc\"")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://shaders/enemy_live_soil.gdshader").contains("#define SOIL_CUT")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://shaders/enemy_live.gdshader").contains("SOIL_CUT")).is_false()
