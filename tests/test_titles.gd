extends GdUnitTestSuite
## 칭호 (TitleRules·TitleBook, 12-24 중간 안): 칭호마다 되는 판·안 되는 판, 옛 저장, 한 판에 한 줄만, 다음 목표, 능력치 0.

var list: TitleList


func before_test() -> void:
	list = TitleList.get_default()
	GameSettings.run_records = {}
	GameSettings.hero_cleared = {}


func _ctx(over := {}) -> Dictionary:
	var c := {"level": 0, "f": 0, "x": 5, "rank": -1, "nofall": false, "nohit": false, "first_win": false, "prev_t": 0.0, "t": 200.0,
		"heroes": 1, "stages": 1, "hero": &"yi_sun_sin", "hero_hell": false}
	c.merge(over, true)
	return c


func _ids(ctx: Dictionary) -> Array:
	return TitleRules.satisfied(list, ctx).map(func(d: TitleDef) -> String: return String(d.id))


func test_list_has_unique_ids() -> void:
	var seen := {}
	for d in list.titles:
		assert_bool(seen.has(d.id)).is_false()
		seen[d.id] = true
	assert_int(list.titles.size()).is_equal(18)  # 열네 가지 + 영웅 넷


func test_each_title_met_and_not_met() -> void:
	assert_array(_ids(_ctx())).is_empty()
	assert_array(_ids(_ctx({"rank": 3}))).contains_exactly(["first_carve"])
	assert_array(_ids(_ctx({"first_win": true}))).contains_exactly(["first_win"])
	assert_array(_ids(_ctx({"f": 1}))).contains_exactly(["rose"])
	assert_array(_ids(_ctx({"f": 3}))).contains_exactly(["rose", "falls3"])
	assert_array(_ids(_ctx({"nofall": true}))).contains_exactly(["at_once"])
	assert_array(_ids(_ctx({"nohit": true}))).contains_exactly(["hair0"])
	assert_array(_ids(_ctx({"nohit": true, "level": 1}))).contains_exactly(["hair1"])
	assert_array(_ids(_ctx({"nohit": true, "level": 2}))).contains_exactly(["hair2", "hell_win"])
	assert_array(_ids(_ctx({"rank": 0}))).contains_exactly(["first_carve", "first_place"])
	assert_array(_ids(_ctx({"prev_t": 215.0}))).contains_exactly(["beat_self"])
	assert_array(_ids(_ctx({"prev_t": 205.0}))).is_empty()  # 십 초 못 미침
	assert_array(_ids(_ctx({"heroes": 2}))).contains_exactly(["two_heroes"])
	assert_array(_ids(_ctx({"heroes": 4}))).contains_exactly(["two_heroes", "four_one"])
	assert_array(_ids(_ctx({"stages": 12}))).contains_exactly(["twelve"])
	assert_array(_ids(_ctx({"level": 2}))).contains_exactly(["hell_win"])


func test_hero_title_needs_that_hero_and_all_hell_stages() -> void:
	assert_array(_ids(_ctx({"hero_hell": true}))).contains_exactly(["hh_yi"])
	assert_array(_ids(_ctx({"hero_hell": true, "hero": &"sejong"}))).contains_exactly(["hh_sejong"])
	assert_array(_ids(_ctx({"hero_hell": false}))).is_empty()


func test_only_one_is_shown_and_known_ones_are_quiet() -> void:
	var c := _ctx({"rank": 0, "nofall": true, "nohit": true})
	var p := TitleRules.pick(list, c, [])
	assert_str(String((p["def"] as TitleDef).id)).is_equal("at_once")  # 귀함이 같으면 목록 먼저
	assert_bool(p["is_new"]).is_true()
	var q := TitleRules.pick(list, c, ["at_once", "hair0", "first_place", "first_carve"])
	assert_bool(q["is_new"]).is_false()
	assert_bool(TitleRules.pick(list, _ctx(), []).is_empty()).is_true()


func test_award_old_save_without_titles_key_and_records_earned() -> void:
	assert_array(TitleBook.earned()).is_empty()  # 옛 저장: 칸 없음
	var r := {"rank": 0}
	TitleBook.award(_ctx({"rank": 0, "f": 1}), r, list)
	assert_bool(r["title_new"]).is_true()
	assert_array(TitleBook.earned()).contains(["first_carve", "rose", "first_place"])
	var r2 := {}
	TitleBook.award(_ctx({"rank": 0, "f": 1}), r2, list)
	assert_bool(r2["title_new"]).is_false()


func test_next_goal_skips_locked_difficulty() -> void:
	var all := []
	for d in list.titles:
		if d.level == 0:
			all.append(String(d.id))
	assert_int(TitleRules.next_goal(list, all, func(_lv: int) -> bool: return false).level).is_greater(0)
	assert_object(TitleRules.next_goal(list, all, func(lv: int) -> bool: return lv > 0)).is_null()
	assert_str(TitleRules.next_goal(list, [], func(_lv: int) -> bool: return false).title).is_equal("첫 새김")


func test_scroll_entry_gets_the_title_tag() -> void:
	RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 0, 200.0, 0, 3)
	RunRecords.tag_entry(&"hansan_1592", 0, 0, "털끝 하나")
	assert_str(String(RunRecords.board(&"hansan_1592", 0)[0]["n"])).is_equal("털끝 하나")
	RunRecords.tag_entry(&"hansan_1592", 0, 9, "x")  # 자리 밖은 무시
	assert_float(TitleSeal.color(2).g).is_not_equal(TitleSeal.color(0).g)
