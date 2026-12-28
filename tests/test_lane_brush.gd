extends GdUnitTestSuite
## 화면을 가로지르는 한 줄 띠의 붓 획 (36, LaneBrush): 어느 띠에 걸리나, 줄이 빈틈없이 차나, 맞는 틀에 다 그어지나.

const LANES := {"res://data/vfx/element/waki_dry_troop.tres": "res://data/enemies/draw/hansan_mid/gun_lane.tres",
	"res://data/vfx/element/kurushima_typhoon_troop.tres": "res://data/enemies/draw/myeongnyang_mid/blade_lane.tres"}


func test_both_lanes_take_the_brush() -> void:
	for el: String in LANES:
		var b := (load(el) as BossElementSet).elite
		var m := (load(LANES[el]) as EnemyAttackData).marks
		assert_bool(LaneBrush.takes(b, m)).override_failure_message(LANES[el]).is_true()


## 양옆 띠·원 표시·제 그림이 있는 띠·붓이 빈 무대는 예전 그대로.
func test_others_stay() -> void:
	var b := (load(LANES.keys()[0]) as BossElementSet).elite
	var m := (load(LANES.values()[0]) as EnemyAttackData).marks.duplicate() as BossMarkData
	assert_bool(LaneBrush.takes(null, m)).is_false()
	assert_bool(LaneBrush.takes(EliteBrushData.new(), m)).is_false()
	m.place = BossMarkData.Place.FLANKS
	assert_bool(LaneBrush.takes(b, m)).is_false()
	m.place = BossMarkData.Place.ACROSS
	m.shape = BossMarkData.Shape.CIRCLE
	assert_bool(LaneBrush.takes(b, m)).is_false()


## 획들이 띠의 처음부터 끝까지 빈틈없이 덮고 밖으로 안 넘는다.
func test_parts_fill_the_lane() -> void:
	var p := LaneBrush.parts(Vector2(10, 20), Vector2.RIGHT, 1500.0, 500.0)
	assert_int(p.size()).is_equal(3)
	var to := 10.0 - 750.0
	for x in p:
		assert_float((x["a"] as Vector2).x).is_less_equal(to + 0.01)
		to = (x["a"] as Vector2).x + float(x["len"])
	assert_float(to).is_equal_approx(760.0, 0.01)
	assert_float(p[0]["at"]).is_equal(0.0)
	assert_float(p[2]["at"]).is_equal(1.0)
	assert_array(LaneBrush.parts(Vector2.ZERO, Vector2.RIGHT, 0.0, 500.0)).is_empty()


## 마지막 획도 맞는 틀에 끝까지.
func test_last_stroke_is_done_at_the_hit() -> void:
	for el: String in LANES:
		var b := (load(el) as BossElementSet).elite
		var full := b.lane.draw_on + b.lane_roll
		assert_float(full).is_less_equal(0.15)
		assert_float(StrokeReveal.progress(EliteBrush.lead_age(full, 0.0) - b.lane_roll, b.lane.draw_on)).is_equal_approx(1.0, 0.001)


## 한산 철포: 갑판 금은 줄 전체에서 맞는 틀에 이미 벌어져 있고, 밝은 결은 띠 안에 있다.
func test_gun_lane_strikes_at_once() -> void:
	var b := (load(LANES.keys()[0]) as BossElementSet).elite
	assert_float(b.lane_hit.run_time).is_equal(0.0)
	assert_float(b.lane_hit.crack_early).is_greater_equal(0.04)
	assert_object(b.lane_edge).is_not_null()
	assert_float(b.lane_edge_at.x + b.lane_edge_at.y * 0.5).is_less_equal(0.5)
	assert_float(b.lane_edge.draw_on).is_less_equal(b.lane.draw_on)


## 비면 금은 맞은 뒤부터 벌어진다 (다른 기술은 예전 그대로).
func test_crack_default_waits() -> void:
	assert_float(BossHitData.new().crack_early).is_equal(0.0)
