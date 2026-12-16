extends GdUnitTestSuite
## 시험 안 가(붓 획 그어짐)·나(칼끝 먹 띠) (12-16): 기본 끔이면 아무것도 붙지 않고, 켜면 진행·마름이 수명 따라 간다.


func after_test() -> void:
	StrokeReveal.data().on = false


func test_progress_reaches_full_at_draw_on() -> void:
	assert_float(StrokeReveal.progress(0.0, 0.08)).is_equal(0.0)
	assert_float(StrokeReveal.progress(0.08, 0.08)).is_equal_approx(1.0, 0.0001)
	assert_float(StrokeReveal.progress(0.04, 0.08)).is_greater(0.5)  # 빨리 그어지고 끝에서 느려진다


func test_off_by_default_attaches_nothing() -> void:
	assert_bool((load(StrokeReveal.PATH) as StrokeRevealData).on).is_false()
	assert_bool((load(BladeTrailFx.PATH) as BladeTrailData).on).is_false()
	var n: Node2D = auto_free(Node2D.new())
	StrokeReveal.attach(n)
	assert_object(n.material).is_null()
	assert_object(BladeTrailFx.attach(n, n, null, &"yi_sun_sin")).is_null()


func test_on_reveals_then_dries_over_life() -> void:
	StrokeReveal.data().on = true
	var n: Node2D = auto_free(Node2D.new())
	StrokeReveal.attach(n)
	var m := n.material as ShaderMaterial
	assert_object(m).is_not_null()
	StrokeReveal.update(n, 0.02, 0.6)
	assert_float(float(m.get_shader_parameter("reveal"))).is_less(1.0)
	assert_float(float(m.get_shader_parameter("erode"))).is_equal(0.0)
	StrokeReveal.update(n, 0.55, 0.6)
	assert_float(float(m.get_shader_parameter("reveal"))).is_equal_approx(1.0, 0.0001)
	assert_float(float(m.get_shader_parameter("erode"))).is_greater(0.5)


func test_blade_colours_are_not_red_or_gold() -> void:
	var d := load(BladeTrailFx.PATH) as BladeTrailData
	assert_bool(d.color.b > d.color.r).is_true()  # 쪽빛 (빨강·금빛이 아님)
	assert_bool((d.heroes["yi_sun_sin"] as Dictionary).has("tip")).is_true()
