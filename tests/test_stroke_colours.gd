extends GdUnitTestSuite
## 공용 획의 세 색 (12-23 사용자 '너무 시커멓지 않니'): 몸(원소색)·테(가는 먹)·밝은 결. 켠 획만 바뀌고 기본은 그림 색 그대로.

const TEX := preload("res://assets/vfx/enemy/waki/wind/wind_stroke.png")


func _stroke(d: ElementStrokeData) -> ShaderMaterial:
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	d.body_tex = TEX
	return ElementStrokeFx.band(parent, d, Vector2.ZERO, Vector2.RIGHT, 300.0, 100.0).material as ShaderMaterial


func test_off_by_default() -> void:
	assert_float(ElementStrokeData.new().body_color.a).is_equal(0.0)
	assert_that(_stroke(ElementStrokeData.new()).get_shader_parameter("body_col")).is_null()


func test_data_turns_it_on() -> void:
	var d := ElementStrokeData.new()
	d.body_color = Color.ORANGE
	d.light_color = Color.WHEAT
	var m := _stroke(d)
	assert_that(m.get_shader_parameter("body_col")).is_equal(Color.ORANGE)
	assert_that(m.get_shader_parameter("rim_col")).is_equal(d.rim_color)
	assert_that(m.get_shader_parameter("light_col")).is_equal(Color.WHEAT)


## 셰이더가 그대로 읽히고 (문법 오류면 목록이 빈다) 세 칸이 있다.
func test_shader_has_the_three_slots() -> void:
	var names: Array = ElementStrokeFx.SHADER.get_shader_uniform_list().map(func(u: Dictionary) -> String: return String(u["name"]))
	for n: String in ["body_col", "rim_col", "light_col"]:
		assert_array(names).contains([n])
