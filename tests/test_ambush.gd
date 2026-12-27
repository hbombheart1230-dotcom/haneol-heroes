extends GdUnitTestSuite
## 4군 숲 매복 (33): 세 무리가 시차로 나오고 길이 수직에서 20도 안, 무리마다 군사 수가 맞고 아래 가장자리에서 시작해 위로 끝, 군사 한 명씩 다름, 첫 무리는 예고 안에서 나옴.

const EVENT := preload("res://data/stages/setpieces/four_garrisons_pajeo.tres")
const SIZE := Vector2(660, 1174)


func _d() -> AmbushSceneData:
	return EVENT.show.scene as AmbushSceneData


func test_data_is_consistent() -> void:
	var d := _d()
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	assert_int(EVENT.sweep.strokes.size()).is_equal(3)
	assert_int(d.crowd.count).is_equal(3 * d.cols * d.rows)
	assert_array(d.warm_textures()).is_not_empty()
	assert_float(EVENT.warn_time + EVENT.sweep.strokes[0].from_u).override_failure_message("첫 무리는 예고 안에서").is_greater(0.0)
	for k: String in ["crowd", "cols", "hero_clear", "rows", "lane_gap", "row_gap", "strag", "over_run", "cycles", "body_tint", "shadow", "shadow_color", "shadow_size", "seed_value", "shake", "snow_tex", "snow_color", "snow_size", "snow_back", "snow_puffs", "leaf_tex", "leaf_color", "leaf_count", "leaf_lead", "leaf_size", "leaf_spread"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()


func test_three_groups_come_out_staggered_from_below_and_cross() -> void:
	var s: Array = EVENT.sweep.strokes
	var last := -INF
	for g in 3:
		assert_float(s[g].from_u).override_failure_message("시차").is_greater(last)
		last = s[g].from_u
		assert_float(AmbushPlan.tilt_deg(s[g], SIZE)).override_failure_message("뒷모습이 어색하지 않은 각").is_less(20.0)
		assert_float(s[g].at(0.0, SIZE).y).is_greater(SIZE.y)  # 화면 아래 밖에서 시작
		assert_float(s[g].at(1.0, SIZE).y).is_less(0.0)  # 위로 지나감
	assert_float(s[2].from_u - s[0].from_u).override_failure_message("세 곳에서 거의 한꺼번에").is_less_equal(0.25)
	assert_float(s[0].at(0.0, SIZE).x).is_less(SIZE.x * 0.1)  # 왼쪽 가장자리 아래
	assert_float(s[2].at(0.0, SIZE).x).is_greater(SIZE.x * 0.9)  # 오른쪽 가장자리 아래
	# 왼쪽·오른쪽 무리는 엇갈림 (시작 x 순서가 끝에서 뒤바뀜)
	assert_bool(s[0].at(0.0, SIZE).x < s[2].at(0.0, SIZE).x and s[0].at(1.0, SIZE).x > s[2].at(1.0, SIZE).x).is_true()


func test_soldiers_have_their_own_slots_and_groups() -> void:
	var d := _d()
	var seen := {}
	for i in d.crowd.count:
		var g := AmbushPlan.group_of(d, i)
		assert_int(g).is_between(0, 2)
		seen[AmbushPlan.slot(d, i % (d.cols * d.rows))] = true
	assert_int(seen.size()).is_equal(d.cols * d.rows)
	assert_int(AmbushPlan.group_of(d, d.crowd.count - 1)).is_equal(2)


func test_head_runs_on_past_the_end_then_stops_after_over_run() -> void:
	var d := _d()
	var s: SetPieceStroke = EVENT.sweep.strokes[1]
	var end := AmbushPlan.head(d, s, s.to_u, SIZE)
	var past := AmbushPlan.head(d, s, s.to_u + 0.1, SIZE)
	assert_float(past.y).is_less(end.y)
	var far := AmbushPlan.head(d, s, s.to_u + 99.0, SIZE)
	assert_float(far.y).is_greater(end.y - SIZE.y * 2.0)
