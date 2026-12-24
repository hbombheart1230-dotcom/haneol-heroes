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
		var h := FoeHuntPlan.stage(st, {"host": st.id, "bosses": [st.id], "mids": []}, d, i)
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


## 같이 오는 다른 전장의 대장도 제 전장 대장과 같은 차림 (영웅 배율·기술 뽑기·난이도판·빠르기)을 입는 길이 하나다.
func test_shapes_and_format() -> void:
	var d := FoeHunt.data()
	assert_vector(Vector2(d.shape(0))).is_equal(Vector2(0, 1))
	assert_vector(Vector2(d.shape(3))).is_equal(Vector2(1, 1))
	assert_vector(Vector2(d.shape(99))).is_equal(Vector2(2, 1))
	assert_float(d.xp_of(0)).is_greater(d.xp_of(2))  # 적장이 적은 앞 칸일수록 경험치를 더 쳐 준다
	assert_bool(d.more_format.contains("%s") and d.more_format.contains("%d")).is_true()
	for id in d.solo_bosses + d.giants:
		assert_bool(ResourceLoader.exists("res://data/enemies/%s.tres" % id)).override_failure_message(String(id)).is_true()


## 미리 읽기: 같이 오는 다른 전장의 대장·중장이 판 시작 읽기 목록 (그림·3D 몸)에 들어간다. 중장 칸은 물결에 이미 있다.
func test_guest_commanders_are_warmed_with_the_host() -> void:
	var d := FoeHunt.data()
	var host := FoeHuntPlan.theme(&"noryang_1598")
	var other := FoeHuntPlan.theme(&"four_garrisons_1443")
	var mid: EnemyData = load("res://data/enemies/elite_warrior.tres")
	var h := FoeHuntPlan.stage(host, {"host": host.id, "bosses": [host.id, other.id], "mids": [mid]}, d, 5)
	assert_array(h.also_warm).is_equal([other.boss, mid])
	var live := StageApply._live_candidates(h)
	for e: EnemyData in [host.boss, other.boss, mid]:
		assert_bool(live.has(e)).override_failure_message(String(e.id)).is_true()
	var sheets := SheetPreload.collect(h)
	for e: EnemyData in [other.boss, mid]:
		for s in SheetPreload.collect(e):
			assert_bool(sheets.has(s)).override_failure_message(String(e.id)).is_true()
	var m := FoeHuntPlan.stage(host, {"host": host.id, "bosses": [], "mids": [mid]}, d, 0)
	assert_array(m.also_warm).is_empty()
	assert_array(host.also_warm).is_empty()  # 원본은 그대로

