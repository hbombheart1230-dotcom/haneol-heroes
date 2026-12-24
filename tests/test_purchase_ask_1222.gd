extends GdUnitTestSuite
## 난이도·원정 단추의 구매 안내 (사용자 12-22): 조건을 못 채웠어도 사 둘 수 있고, 사기 전에 조건이 보이며,
## 산 직후 조건이 남으면 창이 닫히고 무엇을 이기면 열리는지 아래 줄에. 산 뒤·규칙 꺼진 판은 창 없음.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.settings_path, GameSettings.level_cleared, GameSettings.difficulty_id,
		GameSettings.test_open_all, GameSettings.hero_cleared]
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


func test_hell_condition_says_hard_first() -> void:
	var e := load("res://data/difficulty/hell.tres") as DifficultyData
	assert_str(e.buy_condition).contains("어려움으로 이기면")
	assert_str(e.unlock_hint).contains("어려움으로")
