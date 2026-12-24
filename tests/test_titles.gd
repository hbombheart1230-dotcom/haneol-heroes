extends GdUnitTestSuite
## 칭호 (TitleRules·TitleBook, 12-24 중간 안): 칭호마다 되는 판·안 되는 판, 옛 저장, 한 판에 한 줄만, 다음 목표, 능력치 0.

var list: TitleList


var _kept: Array


func before_test() -> void:
	_kept = [GameSettings.run_records, GameSettings.hero_cleared, GameSettings.level_cleared, HitRecordLog.force, GameSettings.settings_path,
		GameSettings.test_open_all, FullUnlock.rules_override, RunRecords.recording]
	RunRecords.recording = true  # 같은 묶음의 시뮬이 꺼 두었을 수 있다 (순서 의존, 12-24)
	list = TitleList.get_default()
	GameSettings.run_records = {}
	GameSettings.hero_cleared = {}


func after_test() -> void:
	PurchaseLockTest.clear()
	GameSettings.run_records = _kept[0]
	GameSettings.hero_cleared = _kept[1]
	GameSettings.level_cleared = _kept[2]
	HitRecordLog.force = _kept[3]
	GameSettings.settings_path = _kept[4]
	GameSettings.test_open_all = _kept[5]
	FullUnlock.rules_override = _kept[6]
	RunRecords.recording = _kept[7]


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
	assert_array(_ids(_ctx({"nohit": true, "level": 2}))).contains_exactly(["hell_win", "hair2"])
	assert_array(_ids(_ctx({"rank": 0}))).contains_exactly(["first_carve", "first_place"])
	assert_array(_ids(_ctx({"prev_t": 215.0}))).contains_exactly(["beat_self"])
	assert_array(_ids(_ctx({"prev_t": 205.0}))).is_empty()  # 십 초 못 미침
	assert_array(_ids(_ctx({"heroes": 2}))).contains_exactly(["two_heroes"])
	assert_array(_ids(_ctx({"heroes": 4}))).contains_exactly(["two_heroes", "four_one"])
	assert_array(_ids(_ctx({"stages": 12}))).contains_exactly(["twelve"])
	assert_array(_ids(_ctx({"level": 2}))).contains_exactly(["hell_win"])


func test_hero_title_needs_that_hero_and_all_hell_stages() -> void:
	assert_array(_ids(_ctx({"hero_hell": true, "level": 2}))).contains_exactly(["hell_win", "hh_yi"])
	assert_array(_ids(_ctx({"hero_hell": true, "level": 2, "hero": &"sejong"}))).contains_exactly(["hell_win", "hh_sejong"])
	assert_array(_ids(_ctx({"hero_hell": false}))).is_empty()
	assert_array(_ids(_ctx({"hero_hell": true}))).is_empty()  # 보통 판에선 안 뜸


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
	assert_int(TitleRules.next_goal(list, all, func(_d: TitleDef) -> bool: return false).level).is_greater(0)
	assert_object(TitleRules.next_goal(list, all, func(d: TitleDef) -> bool: return d.level > 0)).is_null()
	assert_str(TitleRules.next_goal(list, [], func(_d: TitleDef) -> bool: return false).title).is_equal("첫 새김")


func test_scroll_entry_gets_the_title_tag() -> void:
	RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 0, 200.0, 0, 3)
	RunRecords.tag_entry(&"hansan_1592", 0, 0, "털끝 하나")
	assert_str(String(RunRecords.board(&"hansan_1592", 0)[0]["n"])).is_equal("털끝 하나")
	RunRecords.tag_entry(&"hansan_1592", 0, 9, "x")  # 자리 밖은 무시
	assert_float(TitleSeal.color(2).g).is_not_equal(TitleSeal.color(0).g)


## 무료 판(전체판 전)에서는 닫힌 난이도와 원정이 걸린 칭호를 '다음에 노릴 것'으로 권하지 않는다.
func test_free_build_does_not_suggest_locked_titles() -> void:
	HitRecordLog.force = true  # 시험 손잡이가 켜진 판 (test_difficulty_stage_view와 같은 준비)
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.test_open_all = false
	FullUnlock.rules_override = null
	PurchaseLockTest.clear()
	ReleaseLookMode.set_mode(ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT)
	for d in list.titles:
		if d.level > 0 or d.kind == &"stages":
			assert_bool(TitleBook.unreachable(d)).override_failure_message(String(d.id)).is_true()
		else:
			assert_bool(TitleBook.unreachable(d)).override_failure_message(String(d.id)).is_false()
	var done := []
	for d in list.titles:
		if not TitleBook.unreachable(d):
			done.append(String(d.id))
	assert_object(TitleRules.next_goal(list, done, TitleBook.unreachable)).is_null()
	PurchaseLockTest.clear()
	ReleaseLookMode.set_mode(ReleaseLookMode.Mode.OPEN_ALL)
	assert_bool(TitleBook.unreachable(list.by_id(&"hair2"))).is_false()


## 영웅 칭호는 그 영웅 자기 전장 셋 기준, '한 영웅 열두 전장'은 원정(다른 영웅 전장)까지 열두 곳.
func test_campaigns_have_three_stages_and_twelve_counts_expedition() -> void:
	var all := {}
	for h in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var hero: HeroData = load("res://data/heroes/%s.tres" % h)
		assert_int(hero.campaign.ids().size()).is_equal(3)
		for id in hero.campaign.ids():
			all[String(id)] = true
	assert_int(all.size()).is_equal(12)
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(all.keys())}
	var own := PackedStringArray(yi.campaign.ids().map(func(i: StringName) -> String: return String(i)))
	GameSettings.level_cleared = {DifficultyUnlock.OPENED: PackedStringArray(), "yi_sun_sin/2": own}
	var c := TitleBook.ctx_for(yi, 2, {"t": 200.0}, {})
	assert_int(int(c["stages"])).is_equal(12)
	assert_bool(c["hero_hell"]).is_true()  # 자기 전장 셋만 지옥으로 이기면
	GameSettings.hero_cleared = {"yi_sun_sin": own}
	assert_int(int(TitleBook.ctx_for(yi, 0, {"t": 200.0}, {})["stages"])).is_equal(3)  # 자기 전장만으로는 열두가 아님
