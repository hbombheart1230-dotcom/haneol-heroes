extends GdUnitTestSuite
## 순신 칼바람 막타 훑기 (12-21, YiSweepStroke): 찌르기 → 부채 훑기 → 꼬리부터 빠짐. 그림만 — 판정 순간이 훑기 가운데.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _stroke() -> YiSweepStroke:
	var n: YiSweepStroke = auto_free(YiSweepStroke.new())
	n.half = deg_to_rad(220.0) * 0.5
	return n


func test_yi_look_uses_sweep() -> void:
	var s := YI.kit.charge as BladeStormSkill
	assert_bool(s.look.final_sweep).is_true()
	assert_object(s.look.final_stroke_tex).is_not_null()


func test_thrust_grows_narrow_at_start_edge() -> void:
	var n := _stroke()
	var p0 := n.pose(0.0)
	var p1 := n.pose(n.t_in * 0.999)
	assert_float(float(p0["ang"])).is_equal_approx(-n.half, 0.001)
	assert_float(float(p0["len"])).is_less(0.3)
	assert_float(float(p0["w"])).is_less(0.5)
	assert_float(float(p1["len"])).is_greater(0.95)


func test_sweep_middle_is_fan_centre() -> void:
	var n := _stroke()
	var mid := n.pose(n.t_in + n.t_sweep * 0.5)
	assert_float(float(mid["ang"])).is_equal_approx(0.0, 0.001)
	var end := n.pose(n.t_in + n.t_sweep * 0.999)
	assert_float(float(end["ang"])).is_equal_approx(n.half, 0.01)
	assert_float(float(end["tail"])).is_equal_approx(-n.half, 0.001)


func test_out_retracts_from_tail() -> void:
	var n := _stroke()
	var q := n.pose(n.t_in + n.t_sweep + n.t_out * 0.5)
	assert_float(float(q["tail"])).is_greater(-n.half + 0.1)
	assert_float(float(q["ang"])).is_equal_approx(n.half, 0.001)
	var last := n.pose(n.t_in + n.t_sweep + n.t_out * 0.99)
	assert_float(float(last["a"])).is_less(0.05)
	assert_float(float(last["tail"])).is_equal_approx(n.half, 0.01)


func test_spawn_delay_puts_hit_mid_sweep() -> void:
	var n := _stroke()
	var hit_in := 0.5
	assert_float(hit_in - (n.t_in + n.t_sweep * 0.5)).is_equal_approx(0.35, 0.001)
