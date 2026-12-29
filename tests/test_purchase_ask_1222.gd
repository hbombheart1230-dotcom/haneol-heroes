extends GdUnitTestSuite
## 난이도·원정 단추의 구매 안내 (사용자 12-22): 조건을 못 채웠어도 사 둘 수 있고, 사기 전에 조건이 보이며,
## 산 직후 조건이 남으면 창이 닫히고 무엇을 이기면 열리는지 아래 줄에. 산 뒤·규칙 꺼진 판은 창 없음.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.settings_path, GameSettings.level_cleared, GameSettings.difficulty_id,
		GameSettings.test_open_all, GameSettings.hero_cleared, GameSettings.heroes_all_open]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = false
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.test_open_all = false
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = _old[0]
	GameSettings.settings_path = _old[1]
	GameSettings.level_cleared = _old[2]
	GameSettings.difficulty_id = _old[3]
	GameSettings.test_open_all = _old[4]
	GameSettings.hero_cleared = _old[5]
	GameSettings.heroes_all_open = _old[6]
	FullUnlock.rules_override = null


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _screen(cleared: Dictionary = {}) -> StageSelect:
	var stages: Array[StageTheme] = []
	for h: String in ["yi_sun_sin", "sejong"]:
		for sid in _hero(h).campaign.ids():
			var st := StageTheme.new()
			st.id = sid
			stages.append(st)
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var all: Array[HeroData] = [_hero("yi_sun_sin"), _hero("sejong")]
	sel.open(_hero("yi_sun_sin"), CampaignProgress.new(stages, cleared), all)
	return sel


func _won() -> Dictionary:
	var ids := PackedStringArray()
	for sid in _hero("yi_sun_sin").campaign.ids():
		ids.append(String(sid))
		DifficultyUnlock.mark(&"yi_sun_sin", 0, sid)
	return {"yi_sun_sin": ids}


func _buy(sel: StageSelect) -> void:
	GameSettings.full_unlocked = true
	sel.purchase_panel._on_changed()


func test_expedition_not_ready_shows_condition_then_says_it_after_buying() -> void:
	var sel := _screen()
	assert_bool(sel.press(-2)).is_false()
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.condition).contains("이기면 열립니다")
	var tall := sel.purchase_panel.panel_rect().size.y
	_buy(sel)
	assert_bool(sel.purchase_panel.visible).is_false()
	assert_str(sel.notice).contains("먼저 깨야")
	assert_float(tall).is_greater(712.0)


func test_expedition_ready_has_no_condition_and_stays_after_buying() -> void:
	var sel := _screen(_won())
	sel.press(-2)
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.condition).is_empty()
	_buy(sel)
	assert_bool(sel.purchase_panel.visible).is_true()


func test_difficulty_not_ready_closes_after_buying_and_says_what_to_win() -> void:
	var sel := _screen({"sejong": PackedStringArray(["gyeongbokgung_1433"])})  # 다른 영웅으로는 이겨 본 사람 (한 번도 못 이긴 사람은 조건 한 줄만, 사용자 12-24)
	sel.press(-4)
	assert_str(sel.purchase_panel.condition).contains("보통으로 이기면")
	_buy(sel)
	assert_bool(sel.purchase_panel.visible).is_false()
	assert_str(sel.notice).contains("보통으로 이긴 전장")
	var hard := DifficultyList.get_default().entry(&"hard")  # 샀어도 조건 전이면 열리지 않는다
	assert_bool(DifficultyUnlock.is_open(hard, _hero("yi_sun_sin"), _hero("yi_sun_sin"), sel.progress)).is_false()
	sel.press(-4)
	assert_bool(sel.purchase_panel.visible).is_false()  # 산 사람에게 구매 창은 다시 안 나온다


func test_owner_and_rules_off_never_see_the_panel() -> void:
	GameSettings.full_unlocked = true
	var sel := _screen()
	sel.press(-2)
	sel.press(-4)
	assert_bool(sel.purchase_panel.visible).is_false()
	GameSettings.full_unlocked = false
	FullUnlock.rules_override.enabled = false
	sel = _screen()
	sel.press(-2)
	sel.press(-4)
	assert_bool(sel.purchase_panel.visible).is_false()


## '네 영웅을 바로 고르기'는 셋이 아직 안 열린 사람에게만 (main 12-29). 열린 사람은 넷 줄, 창도 그만큼만 짧다. 떠 있는 채 사도 창은 그대로.
func test_pick_line_only_while_heroes_are_shut() -> void:
	var panel: PurchasePanel = auto_free(PurchasePanel.new())
	add_child(panel)
	GameSettings.heroes_all_open = false
	panel.open()
	assert_array(panel.lines).is_equal(PurchasePanel.LINES)
	var tall := panel.panel_rect().size.y
	GameSettings.full_unlocked = true
	panel._on_changed()
	assert_float(panel.panel_rect().size.y).is_equal(tall)
	GameSettings.full_unlocked = false
	GameSettings.heroes_all_open = true
	panel.open()
	assert_array(panel.lines).is_equal(["나머지 영웅의 뒤 전장", "원정 (다른 영웅의 전장)", "어려움 · 지옥", "끝없는 싸움 · 적장 사냥"])
	assert_float(panel.panel_rect().size.y).is_equal(tall - PurchasePanel.ROW)


## 열리는 것 다섯 줄·넷 줄: 폰·폴드, 조건이 있든 없든 값 줄 위에서 끝나고 빈 자리도 없고, 영어도 창 폭 안에 들어간다.
func test_lines_fit_above_the_price() -> void:
	assert_int(PurchasePanel.LINES.size()).is_equal(5)
	var panel: PurchasePanel = auto_free(PurchasePanel.new())
	add_child(panel)
	for en: bool in [false, true]:
		Loc.apply(Loc.EN if en else Loc.KO)
		for s: String in PurchasePanel.LINES:
			if en:
				assert_str(Loc.t(s)).is_not_equal(s)
			var px := UiStyle.fit_px(UiStyle.BODY_FONT, "· " + Loc.t(s), 28, 648.0 - 96.0, 16)
			assert_int(px).override_failure_message(s).is_greater_equal(22)
			assert_float(UiStyle.BODY_FONT.get_string_size("· " + Loc.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x).is_less_equal(648.0 - 95.0)
		for k in 4:
			var wait: String = "" if k < 2 else "가\n나"
			panel.condition = wait
			panel.lines = PurchasePanel.LINES.slice(0, 5 - k % 2)
			var p := panel.panel_rect()
			var last := 214.0 + (PurchasePanel.WAIT_H if wait != "" else 0.0) + (panel.lines.size() - 1) * PurchasePanel.ROW
			var price_top := p.size.y - 346.0 - PurchasePanel.PRICE_ROW * (panel.price_rows(p.size.x).size() - 1) - PurchasePanel.PRICE_PX
			assert_float(last + 8.0).is_less_equal(price_top)
			assert_float(price_top - last).is_less(80.0)  # 줄이 빠져도 빈 자리가 안 생긴다
			assert_float(p.size.y).is_less_equal(1280.0 - 80.0)
	Loc.apply(Loc.KO)


func test_hell_condition_says_hard_first() -> void:
	var e := load("res://data/difficulty/hell.tres") as DifficultyData
	assert_str(e.buy_condition).contains("어려움으로 이기면")
	assert_str(e.unlock_hint).contains("어려움으로")
