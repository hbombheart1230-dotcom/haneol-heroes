extends GdUnitTestSuite
## 모으기 조준이 어두운 바닥에서도 보이게 (35, 사용자 노량 '조준 선이 아예 안 보여'): 한지색 획과 먹 획이 나란한 두 빛깔 한 획.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _data(id: String) -> ChargeMarkerData:
	return (load("res://data/heroes/%s.tres" % id) as HeroData).charge_marker


## 네 영웅 모두: 밝은 획과 어두운 획의 밝기가 멀고 (어느 바닥이든 하나는 0.3 넘게 다르다), 붉은색·보라 아님.
func test_every_hero_has_a_light_and_a_dark_stroke() -> void:
	for id: String in HEROES:
		var d := _data(id)
		var light := d.aim_rim.get_luminance()
		var dark := d.aim_ink.get_luminance()
		for i in 11:
			var ground := i / 10.0
			var best := maxf(absf(light - ground) * d.aim_rim.a, absf(dark - ground) * d.aim_ink.a)
			assert_float(best).override_failure_message("%s floor %.1f" % [id, ground]).is_greater(0.3)
		assert_float(d.aim_rim.r - d.aim_rim.g).override_failure_message(id + " red").is_less(0.1)
		assert_float(d.aim_rim.b - d.aim_rim.g).override_failure_message(id + " purple").is_less(0.05)


## 칼바람은 색만 넘겨 공통 값(base)을 쓴다: 순신 값이 공통 값과 달라지면 부채만 안 바뀐다.
func test_fan_shares_the_common_values() -> void:
	var d := _data("yi_sun_sin")
	var b := ChargeAim.base()
	for p in ["aim_rim", "aim_ink", "aim_rim_k", "aim_core_k", "aim_split"]:
		assert_that(d.get(p)).override_failure_message(p).is_equal(b.get(p))


## 두 획은 겹쳐서 한 획으로 읽히고(사이가 뜨지 않음), 먹이 한지색을 다 덮지 않는다. 알파 0이면 예전 먹 획 그대로.
func test_twin_strokes_overlap_but_both_show() -> void:
	var d := ChargeMarkerData.new()
	var w := ChargeAim.twin(20.0, d)
	assert_float(w[3] - w[1] * 0.5).is_less(w[2] + w[0] * 0.5)  # 먹 안쪽 끝이 한지색 안에
	assert_float((w[3] - w[1] * 0.5) - (w[2] - w[0] * 0.5)).is_greater(20.0 * 0.4)  # 한지색이 예전 굵기 0.4 넘게 남는다
	d.aim_rim.a = 0.0
	assert_array(Array(ChargeAim.twin(20.0, d))).is_equal([0.0, 20.0, 0.0, 0.0])


## 먹 쪽: 휜 획은 안쪽(어느 쪽으로 겨누든), 곧은 획은 화면 아래.
func test_ink_sits_inside_a_curve_and_below_a_line() -> void:
	for turn in 8:
		var arc := PackedVector2Array()
		for i in 25:
			arc.append(Vector2.from_angle(turn * PI / 4.0 + lerpf(-1.6, 1.6, i / 24.0)) * 250.0)
		assert_float(ChargeAim.ink_side(arc)).is_equal(1.0)  # 각이 늘어나는 호의 왼 법선 = 가운데 쪽
		arc.reverse()
		assert_float(ChargeAim.ink_side(arc)).is_equal(-1.0)
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2(1, -3), Vector2(-2, 1)]:
		var side := ChargeAim.ink_side(PackedVector2Array([Vector2.ZERO, way * 0.5, way]))
		assert_float((Vector2(-way.y, way.x) * side).y).is_greater(0.0)


## 쿨타임 중에는 한지색도 같은 배율로 흐리게.
func test_waiting_dims_the_light_stroke_too() -> void:
	var d := _data("yi_sun_sin")
	var dim := ChargeView._dimmed(d)
	assert_float(dim.aim_rim.a).is_equal_approx(d.aim_rim.a * d.wait_dim, 0.001)
	assert_float(dim.aim_ink.a).is_equal_approx(d.aim_ink.a * d.wait_dim, 0.001)
