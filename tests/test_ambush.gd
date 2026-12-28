extends GdUnitTestSuite
## 4군 숲 매복 (33): 왼쪽·오른쪽·가운데 세 곳에서 거의 한꺼번에 튀어나옴, 왼쪽·오른쪽은 가장자리 3분의 1을 따라 위로 살짝 벌어지고 가운데는 둘로 갈라져 좌우로 합류, 길은 수직에서 20도 안, 군사 수가 맞고 저마다 다름, 첫 무리는 예고 안에서 나옴.

const EVENT := preload("res://data/stages/setpieces/four_garrisons_pajeo.tres")
const SIZE := Vector2(660, 1174)


func _d() -> AmbushSceneData:
	return EVENT.show.scene as AmbushSceneData


func test_data_is_consistent() -> void:
	var d := _d()
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	assert_int(EVENT.sweep.strokes.size()).is_equal(d.group_sizes.size())
	assert_int(d.crowd.count).is_equal(AmbushPlan.total(d))
	assert_int(AmbushPlan.total(d)).is_less_equal(30)  # 몸 사이가 보이게
	assert_float(d.hero_clear).is_greater_equal(100.0)
	assert_float(d.body_tint.g).is_greater(0.85)  # 덧입힘은 살짝만
	assert_array(d.warm_textures()).is_not_empty()
	assert_float(EVENT.warn_time + EVENT.sweep.strokes[0].from_u).override_failure_message("첫 무리는 예고 안에서").is_greater(0.0)
	for k: String in ["crowd", "group_sizes", "cols", "hero_clear", "lane_gap", "row_gap", "strag", "over_run", "cycles", "body_tint", "shadow", "shadow_color", "shadow_size", "seed_value", "shake", "snow_tex", "snow_color", "snow_size", "snow_back", "snow_puffs", "leaf_tex", "leaf_color", "leaf_count", "leaf_lead", "leaf_size", "leaf_spread"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()


func test_three_places_almost_at_once_edges_fan_and_center_splits() -> void:
	var s: Array = EVENT.sweep.strokes
	var lo := INF
	var hi := -INF
	for st in s:
		lo = minf(lo, st.from_u)
		hi = maxf(hi, st.from_u)
		assert_float(AmbushPlan.tilt_deg(st, SIZE)).override_failure_message("뒷모습이 어색하지 않은 각").is_less(20.0)
		assert_float(st.at(0.0, SIZE).y).is_greater(SIZE.y)  # 화면 아래 밖에서 시작
		assert_float(st.at(1.0, SIZE).y).is_less(0.0)  # 위로 지나감
	assert_float(hi - lo).override_failure_message("세 곳에서 거의 한꺼번에").is_less_equal(0.25)
	assert_float(s[0].at(0.0, SIZE).x).is_less(SIZE.x * 0.2)  # 왼쪽 가장자리 아래
	assert_float(s[3].at(0.0, SIZE).x).is_greater(SIZE.x * 0.8)  # 오른쪽 가장자리 아래
	assert_float(s[0].at(1.0, SIZE).x).override_failure_message("왼쪽 무리는 왼쪽 3분의 1에 머묾").is_less(SIZE.x / 3.0)
	assert_float(s[3].at(1.0, SIZE).x).is_greater(SIZE.x * 2.0 / 3.0)
	# 가운데 무리는 같은 자리에서 둘로 갈라져 좌우로
	assert_float(absf(s[1].at(0.0, SIZE).x - s[2].at(0.0, SIZE).x)).is_less(1.0)
	assert_float(s[1].at(1.0, SIZE).x).is_less(SIZE.x * 0.5)
	assert_float(s[2].at(1.0, SIZE).x).is_greater(SIZE.x * 0.5)


func test_soldiers_have_their_own_slots_and_groups() -> void:
	var d := _d()
	var per_group := {}
	for i in d.crowd.count:
		var g := AmbushPlan.group_of(d, i)
		per_group[g] = int(per_group.get(g, 0)) + 1
		assert_int(AmbushPlan.index_in_group(d, i)).is_between(0, d.group_sizes[g] - 1)
	for g in d.group_sizes.size():
		assert_int(per_group[g]).is_equal(d.group_sizes[g])
	var seen := {}
	for k in d.group_sizes[0]:
		seen[AmbushPlan.slot(d, k)] = true
	assert_int(seen.size()).is_equal(d.group_sizes[0])


func test_head_runs_on_past_the_end_then_stops_after_over_run() -> void:
	var d := _d()
	var s: SetPieceStroke = EVENT.sweep.strokes[1]
	var end := AmbushPlan.head(d, s, s.to_u, SIZE)
	var past := AmbushPlan.head(d, s, s.to_u + 0.1, SIZE)
	assert_float(past.y).is_less(end.y)
	var far := AmbushPlan.head(d, s, s.to_u + 99.0, SIZE)
	assert_float(far.y).is_greater(end.y - SIZE.y * 2.0)
