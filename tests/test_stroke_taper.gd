extends GdUnitTestSuite
## 폭이 줄어드는 띠의 그림 결이 톱니로 꺾이지 않는다 (12-28 와키 필살: 마디 네모를 세모 둘로 나누면 두 세모의 결이 다른 쪽을 본다).
## 셰이더(ink_stroke taper)와 같은 셈으로 그림의 한 줄(폭 위치 V)이 지나는 자리를 구해, 두 가장자리를 곧게 나눈 자리와 견준다.

const V := 0.5  # 한가운데 결이 가장 크게 꺾였다


func test_grain_runs_straight_through_the_taper() -> void:
	var fx := _ring()
	for span: Vector2 in [Vector2(0, 0.95), Vector2(0.25, 1)]:
		fx._build(span.x, span.y)
		var worst := 0.0
		var plain := 0.0
		for i in fx._pts.size() / 2 - 1:
			var k := i * 2
			var w0 := floorf(fx._uvs[k].y)
			var w1 := floorf(fx._uvs[k + 2].y)
			# 마디를 가르는 선(k+1 → k+2) 위에서 그림의 V 줄이 지나는 자리
			var a0 := fx._pts[k + 1]
			var a1 := fx._pts[k + 2]
			var t := (1.0 - V) * w0 / ((1.0 - V) * w0 + V * w1)
			var line_a := fx._pts[k].lerp(fx._pts[k + 1], V)
			var line_b := fx._pts[k + 2].lerp(fx._pts[k + 3], V)
			worst = maxf(worst, _off(a0.lerp(a1, t), line_a, line_b))
			plain = maxf(plain, _off(a0.lerp(a1, 1.0 - V), line_a, line_b))
		assert_float(plain).is_greater(3.0)  # 폭을 안 실으면 이만큼 튀었다
		assert_float(worst).override_failure_message("%s 튐 %.2fpx (전 %.2f)" % [span, worst, plain]).is_less(0.5)


## 폭 번호를 떼면 그림 자리는 그대로이고, 셰이더가 켜져 있다.
func test_uv_keeps_the_picture_place() -> void:
	var fx := _ring()
	fx._attach()
	assert_float((fx.material as ShaderMaterial).get_shader_parameter("taper")).is_equal(1.0)
	fx._build(0.0, 1.0)
	for i in fx._uvs.size():
		var v := (fx._uvs[i].y - floorf(fx._uvs[i].y)) * 2.0
		assert_float(v).is_equal_approx(float(i % 2), 0.001)
	assert_float(ElementStrokeFx.width_no(0.0)).is_equal(1.0)
	assert_float(ElementStrokeFx.width_no(9999.0)).is_equal(4000.0)


## 다른 획(영웅 칼끝·StrokeReveal)은 켜지 않는다: 기본은 예전 그대로.
func test_off_by_default() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/ink_stroke.gdshader")
	assert_bool(code.contains("uniform float taper = 0.0;")).is_true()


func _ring() -> ElementStrokeFx:
	var fx: ElementStrokeFx = auto_free(ElementStrokeFx.new())
	fx.data = (load("res://data/vfx/element/waki_wind.tres") as BossElementSet).ring
	fx.tex = fx.data.body_tex
	fx.radius = 260.0
	fx.half = PI / 4.0 * fx.data.sweep_k
	fx.spiral_in = 0.5
	fx.spiral_out = 1.03
	fx.width = 190.0
	return fx


static func _off(p: Vector2, a: Vector2, b: Vector2) -> float:
	return absf((p - a).dot((b - a).normalized().orthogonal()))
