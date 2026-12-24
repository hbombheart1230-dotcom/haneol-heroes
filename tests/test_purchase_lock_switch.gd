extends GdUnitTestSuite
## 시험판 '구매 잠금 켜기' (사용자 12-22): 켜면 정식 판처럼 잠기고 가짜 창구로 사 볼 수 있다. 끄면 원래대로.
## 진짜 구매 기록(full_unlocked·구매 파일)과 깬 기록은 건드리지 않는다. 출시 빌드 기준에서는 켤 수 없다.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.settings_path, GameSettings.level_cleared, GameSettings.difficulty_id,
		GameSettings.test_open_all, GameSettings.hero_cleared, HitRecordLog.force, FullUnlock.rules_override,
		GameSettings.tips_seen.duplicate(), PurchaseStore.unacked, GameSettings.save_failed_path]
	HitRecordLog.force = true  # 화면 없는 시험에서도 시험판 스위치가 켜지게
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	PurchaseLockTest.clear()
	GameSettings.full_unlocked = false
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.difficulty_id = &"normal"
	GameSettings.test_open_all = false
	FullUnlock.rules_override = null


func after_test() -> void:
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = _old[0]
	GameSettings.settings_path = _old[1]
	GameSettings.level_cleared = _old[2]
	GameSettings.difficulty_id = _old[3]
	GameSettings.test_open_all = _old[4]
	GameSettings.hero_cleared = _old[5]
	HitRecordLog.force = _old[6]
	FullUnlock.rules_override = _old[7]
	GameSettings.tips_seen = _old[8]
	PurchaseStore.unacked = _old[9]
	GameSettings.save_failed_path = _old[10]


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
	sel.open(_hero("sejong"), CampaignProgress.new(stages, cleared), all)  # 순신은 세 칸이 무료: 세종으로
	return sel


func _first_slot_won() -> Dictionary:
	var first: StringName = _hero("sejong").campaign.ids()[0]
	DifficultyUnlock.mark(&"sejong", 0, first)
	return {"sejong": PackedStringArray([String(first)])}


func test_off_is_as_now() -> void:
	assert_bool(FullUnlock.enforcing()).is_false()
	var sel := _screen(_first_slot_won())
	sel.press(-4)
	sel.press(-2)
	assert_bool(sel.purchase_panel.visible).is_false()


func test_on_locks_and_all_three_places_ask() -> void:
	PurchaseLockTest.toggle()
	assert_bool(FullUnlock.enforcing()).is_true()
	assert_bool((load(FullUnlock.RULES_PATH) as FullUnlockRules).enabled).is_false()

	var sel := _screen({"yi_sun_sin": PackedStringArray(["hansan_1592"])})  # 다른 영웅으로 이겨 본 사람
	sel.press(-4)  # 난이도
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.condition).contains("이기면 열립니다")
	assert_bool(sel.purchase_panel.service is TrialPurchaseService).is_true()
	sel.purchase_panel.close()

	sel.press(-2)  # 원정
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.condition).contains("이기면 열립니다")
	sel.purchase_panel.close()

	var sel2 := _screen(_first_slot_won())  # 2장 칸: 앞 전장을 이긴 뒤
	assert_bool(sel2.press(1)).is_false()
	assert_bool(sel2.purchase_panel.visible).is_true()
	assert_str(sel2.purchase_panel.reason).contains("전체판")


func test_trial_buy_opens_without_touching_real_purchase() -> void:
	PurchaseStore.unacked = PackedStringArray(["tok"])
	GameSettings.save_settings()
	PurchaseLockTest.toggle()
	var sel := _screen(_first_slot_won())
	sel.press(1)
	var store := PurchaseStore.path(GameSettings.settings_path)
	var store_before := FileAccess.get_file_as_bytes(store)
	var save_before := FileAccess.get_file_as_bytes(GameSettings.settings_path)
	sel.purchase_panel.service.buy()
	assert_bool(FullUnlock.owned()).is_true()
	assert_bool(PurchaseLockTest.bought()).is_true()
	sel.purchase_panel.service.restore()
	sel.purchase_panel.service.on_resumed()
	assert_bool(FullUnlock.owned()).is_true()
	assert_bool(GameSettings.full_unlocked).is_false()
	assert_bool(FileAccess.get_file_as_bytes(GameSettings.settings_path) == save_before).is_true()  # 사 보기는 진행 저장을 안 씀
	PurchaseLockTest.toggle()  # 끔: 원래대로 (난이도·연 목록을 돌려놓으며 저장)
	assert_bool(FullUnlock.owned()).is_false()
	assert_bool(FullUnlock.enforcing()).is_false()
	PurchaseLockTest.toggle()  # 다시 켜면 안 산 상태
	assert_bool(FullUnlock.owned()).is_false()
	assert_bool(FileAccess.get_file_as_bytes(store) == store_before).is_true()
	assert_array(PurchaseStore.unacked).contains_exactly(["tok"])


func test_toggling_keeps_records_and_chosen_difficulty() -> void:
	var cleared := _first_slot_won()
	GameSettings.hero_cleared = cleared.duplicate(true)
	GameSettings.difficulty_id = &"hard"
	DifficultyUnlock.ensure_opened(GameSettings.level_cleared)  # 저장이 늘 넣는 빈 목록 칸
	var records := GameSettings.level_cleared.duplicate(true)
	PurchaseLockTest.toggle()
	var sel := _screen(cleared)
	sel.press(-4)
	sel.purchase_panel.close()
	PurchaseLockTest.toggle()
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	assert_dict(GameSettings.hero_cleared).is_equal(cleared)
	assert_dict(GameSettings.level_cleared).is_equal(records)


func test_open_all_is_ignored_while_on_and_kept() -> void:
	GameSettings.test_open_all = true
	assert_bool(OpenAll.on()).is_true()
	PurchaseLockTest.toggle()
	assert_bool(OpenAll.on()).is_false()
	assert_bool(GameSettings.test_open_all).is_true()
	PurchaseLockTest.toggle()
	assert_bool(OpenAll.on()).is_true()


func test_release_build_cannot_use_it() -> void:
	assert_bool(PurchaseLockTest.allowed(false)).is_false()
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	assert_array(ReleaseGate.problems(r)).is_empty()


func test_settings_row_toggles_it() -> void:
	var scr: TestSettingsScreen = auto_free(TestSettingsScreen.new())
	add_child(scr)
	assert_str(scr.label_of(0)).is_equal("열림")
	GameSettings.test_open_all = true
	assert_str(scr.value_of(0)).is_equal("모두 열기")
	scr.press(0)  # 모두 열기 → 출시판처럼 (안 삼): 구매 잠금이 켜지고 모두 열기는 꺼진다 (저장값은 건드리지 않고 켠 동안 무시)
	assert_str(scr.value_of(0)).is_equal("출시판처럼 (안 삼)")
	assert_bool(PurchaseLockTest.on()).is_true()
	assert_bool(PurchaseLockTest.bought()).is_false()
	assert_str(ReleaseLookMode.badge()).is_equal("출시판처럼 · 안 삼")
	scr.press(0)
	assert_str(scr.value_of(0)).is_equal("출시판처럼 (삼)")
	assert_bool(PurchaseLockTest.bought()).is_true()
	assert_str(ReleaseLookMode.badge()).is_equal("출시판처럼 · 삼")
	scr.press(0)
	assert_str(scr.value_of(0)).is_equal("모두 열기")
	assert_bool(PurchaseLockTest.on()).is_false()
	assert_str(ReleaseLookMode.badge()).is_equal("")
	GameSettings.load_settings()
	assert_bool(GameSettings.test_open_all).is_true()
