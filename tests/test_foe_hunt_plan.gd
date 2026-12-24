extends GdUnitTestSuite
## 적장 사냥의 칸 짜기 (FoeHuntPlan): 공통 벌판, 바퀴마다 겹치는 적장. (칸 셈·졸병 없음·잠금은 test_foe_hunt)

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _stage(id: StringName) -> StageTheme:
	return load("res://data/stages/%s.tres" % id)


func _each(f: Callable) -> void:
	for h: String in HEROES:
		var slots := (load("res://data/heroes/%s.tres" % h) as HeroData).campaign.slots
		for i in slots.size():
			f.call(_stage(slots[i].id), i)


## 지도는 공통 벌판 하나 (사용자 12-24 "맵도 바꿔, 공통 맵으로"): 바닥·걷는 터·소품은 벌판 것, 적·대장·이름·음악은 제 전장 것.
func test_every_stage_fights_on_the_common_field() -> void:
	var d := FoeHunt.data()
	var field: StageTheme = load(d.field)
	assert_str(String(field.id)).is_equal("survival_field")
	for k in FoeHuntPlan.MAP_KEYS:
		assert_bool(k in field).override_failure_message(String(k)).is_true()
	_each(func(st: StageTheme, i: int) -> void:
		var h := FoeHuntPlan.stage(st, d, i)
		var why := String(st.id)
		assert_array(Array(h.walk_area)).override_failure_message(why).is_equal(Array(field.walk_area))
		assert_object(h.floor_tile).override_failure_message(why).is_same(field.floor_tile)
		assert_bool(h.background_rect == field.background_rect and h.background_path == field.background_path).override_failure_message(why).is_true()
		assert_array(h.hazards).override_failure_message(why).is_empty()
		assert_object(h.breakable).override_failure_message(why).is_null()
		assert_object(h.survival).override_failure_message(why).is_null()  # 끝없는 싸움의 물결 규칙은 안 따라온다
		assert_str(String(h.id)).is_equal(String(st.id))
		assert_str(h.title).is_equal(FoeHuntPlan.leader(st))
		assert_str(h.year_label).is_equal(FoeHuntPlan.rank(st))
		assert_bool(h.title.contains(st.title)).is_false()  # 벌판인데 전장 이름이면 헷갈린다
		assert_object(h.boss).is_same(st.boss)
		assert_bool(h.song == st.song and h.element == st.element and h.smarts == st.smarts).override_failure_message(why).is_true())
	assert_object(field.survival).is_not_null()  # 원본 벌판은 그대로


## 바퀴가 돌수록 적장이 겹친다: 정예 무리에 하나씩, 중장 무리에 진짜 중장이 하나 더 (한도까지).
func test_later_rounds_stack_more_commanders() -> void:
	var d := FoeHunt.data()
	var st := _stage(&"hansan_1592")
	var r0 := FoeHuntPlan.stage(st, d, 0, 3)
	var r1 := FoeHuntPlan.stage(st, d, 3, 3)
	var r9 := FoeHuntPlan.stage(st, d, 27, 3)
	assert_int(r1.waves.waves[0].enemies.size()).is_equal(r0.waves.waves[0].first_count * d.groups + d.groups)
	assert_int(r1.waves.waves[0].first_count).is_equal(r0.waves.waves[0].first_count + 1)
	assert_int(r1.waves.waves[1].elite_group.size()).is_equal(r0.waves.waves[1].elite_group.size() + 1)
	assert_int(r9.waves.waves[0].first_count).is_equal(r0.waves.waves[0].first_count + d.elite_more)
	assert_int(r9.waves.waves[1].elite_group.size()).is_equal(r0.waves.waves[1].elite_group.size() + d.mid_more)
	assert_int(st.waves.waves[2].elite_group.size()).is_equal(3)  # 원본은 그대로
