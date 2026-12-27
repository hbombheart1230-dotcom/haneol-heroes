extends GdUnitTestSuite
## 갈로한 필살의 말 떼 (33, Stampede): 앞장선 말은 칠 때 정확히 영웅 자리에, 말마다 빠르기·크기가 다르고, 띠를 안 벗어나고, 다 지나간 뒤에 사라진다.

const FRAME := "res://data/combat/boss_frame_galohan.tres"


func _field(way: Vector2, area := Rect2()) -> Stampede:
	var f := load(FRAME) as BossFrameData
	var v: Stampede = auto_free(f.pilsal_field.make())
	v.area = area
	v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2(30, -20), way, f.pilsal_range_exit, f.pilsal_range_size, 0.8, StrikeField.FAR)
	add_child(v)
	v.set_process(false)
	return v


func test_the_leader_arrives_with_the_blow() -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		var v := _field(way)
		var a := v.d as StampedeData
		assert_int(a.riders.size()).is_between(4, 5)
		assert_float((v.foot(0, 0.0) - v.center).dot(v.way)).is_equal_approx(0.0, 0.001)
		assert_float(a.riders[0].z).is_equal(Array(a.riders).map(func(r: Vector4) -> float: return r.z).max())  # 주연 하나
		for i in range(1, a.riders.size()):
			assert_float((v.foot(i, 0.0) - v.center).dot(v.way)).is_less(-90.0)


## 저마다 달린다: 빠르기도 크기도 같은 말이 없고, 띠 안에서만 달리고, 한 덩어리로 겹치지 않는다.
func test_every_horse_runs_on_its_own() -> void:
	var v := _field(Vector2.RIGHT)
	var a := v.d as StampedeData
	var paces := {}
	var sizes := {}
	for r in a.riders:
		paces[r.w] = true
		sizes[r.z] = true
	assert_int(paces.size()).is_equal(a.riders.size())
	assert_int(sizes.size()).is_equal(a.riders.size())
	for n in 100:
		var left := 0.8 - n * 0.02
		for i in a.riders.size():
			assert_float(absf((v.foot(i, left) - v.center).dot(v.way.orthogonal()))).is_less(v.exit - StrikeField.EDGE)
			for j in range(i + 1, a.riders.size()):
				assert_float(v.foot(i, left).distance_to(v.foot(j, left))).override_failure_message("%d %d %.2f" % [i, j, left]).is_greater(60.0)


## 흙은 그 말이 지나는 바로 그때, 맞는 띠 안에서만 인다 (먼지 끝도).
func test_the_ground_breaks_where_and_when_a_hoof_lands() -> void:
	for deg in range(0, 360, 45):
		var v := _field(Vector2.from_angle(deg_to_rad(deg)))
		assert_int(v._rows.size()).is_between(40, 260)
		for r in v._rows:
			var at := r["at"] as Vector2
			assert_bool(v.fits(at, Vector2.ZERO)).is_true()
			var near := INF
			for i in (v.d as StampedeData).riders.size():
				near = minf(near, v.foot(i, -float(r["delay"])).distance_to(at))
			assert_float(near).override_failure_message("%d도 %s" % [deg, at]).is_less(40.0)
			if float(r["size"]) > 48.0:
				assert_bool(v.fits(at, Vector2(0.0, -0.95) * float(r["size"]))).is_true()


## 좁은 자리에서 띠가 좁혀지면 말도 흙도 좁혀진 띠 안에.
func test_a_narrow_lane_keeps_the_herd_in() -> void:
	var f := load(FRAME) as BossFrameData
	var v: Stampede = auto_free(f.pilsal_field.make())
	v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2.ZERO, Vector2.RIGHT, 130.0, f.pilsal_range_size, 0.8, StrikeField.FAR)
	for r in v._rows:
		assert_bool(v.fits(r["at"], Vector2.ZERO)).is_true()
	for i in (v.d as StampedeData).riders.size():
		for n in 20:
			assert_float(absf(v.foot(i, 0.8 - n * 0.1).y)).is_less(130.0 - StrikeField.EDGE)


## 마지막 말이 띠 끝을 지난 뒤에야 걷힌다 (화면 가운데서 툭 사라지지 않게). 넓은 화면에서도.
func test_nobody_vanishes_on_screen() -> void:
	for area: Rect2 in [Rect2(-300, -500, 660, 1000), Rect2(-700, -720, 1460, 1440)]:
		var v := _field(Vector2.RIGHT, area)
		var end := v.d.stay.y + v.d.fade + v._last
		for i in (v.d as StampedeData).riders.size():
			assert_float(v.foot(i, -end).x).is_greater(minf(area.end.x + 100.0, v.center.x + Stampede.FAR_PX - Stampede.FADE))


func test_warmed_only_where_used() -> void:
	assert_array(FxWarmup.collect([load(FRAME)])["flow"]).contains([Stampede.SHADER])
	assert_array(FxWarmup.collect([load("res://data/combat/frame_gyeongbok.tres")])["flow"]).not_contains([Stampede.SHADER])
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	assert_bool(StrikeField.warm_shader(host, Stampede.SHADER)).is_true()
