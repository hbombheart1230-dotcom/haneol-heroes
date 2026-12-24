extends GdUnitTestSuite
## 난이도 단추가 전장 하나하나가 아니라 화면 전체인 것을 말없이 두지 않는다 (사용자 12-23 "한산 보통만 깼는데 명량 어려움이 열리네"):
## 열림 규칙은 그대로 — 칸마다 (DifficultyUnlock) — 이고, 패에 낮춰 뛴다고 보이게 (StageCardLowered), 시험 화면 열림 줄은 세 단계 (ReleaseLookMode).

var _old: Array


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.level_cleared, GameSettings.hero_cleared, GameSettings.difficulty_id,
		GameSettings.test_open_all, HitRecordLog.force, FullUnlock.rules_override]
	HitRecordLog.force = true
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	PurchaseLockTest.clear()
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.difficulty_id = &"normal"
	GameSettings.test_open_all = false
	FullUnlock.rules_override = null


func after_test() -> void:
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old[0]
	GameSettings.level_cleared = _old[1]
	GameSettings.hero_cleared = _old[2]
	GameSettings.difficulty_id = _old[3]
	GameSettings.test_open_all = _old[4]
	HitRecordLog.force = _old[5]
	FullUnlock.rules_override = _old[6]


func _yi() -> HeroData:
	return load("res://data/heroes/yi_sun_sin.tres")


func _progress(cleared: Dictionary) -> CampaignProgress:
	var stages: Array[StageTheme] = []
	for id in _yi().campaign.ids():
		var st := StageTheme.new()
		st.id = id
		stages.append(st)
	return CampaignProgress.new(stages, cleared)


func _hard() -> DifficultyData:
	return DifficultyList.get_default().entry(&"hard")


func _won_first_normal() -> Dictionary:
	var first: StringName = _yi().campaign.ids()[0]
	DifficultyUnlock.mark(_yi().id, 0, first)
	return {"yi_sun_sin": PackedStringArray([String(first)])}


## 새 저장 + 첫 칸만 보통으로 깸: 어려움은 첫 칸만 열림, 둘째 칸은 닫힘 (단추는 '어디서든'이라 열림으로 보임).
func test_new_save_opens_only_the_won_slot() -> void:
	var cleared := _won_first_normal()
	var p := _progress(cleared)
	var ids := _yi().campaign.ids()
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, ids[0])).is_true()
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, ids[1])).is_false()
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p)).is_true()  # 단추: 어느 칸이든
	GameSettings.difficulty_id = &"hard"
	assert_str(String(DifficultyUnlock.effective_id(&"hard", _yi(), _yi(), p, null, ids[1]))).is_equal("normal")


## 구매 잠금 켬(안 삼): 어려움은 어디서도 닫힘 (사야 열림).
func test_lock_on_closes_hard_everywhere() -> void:
	var p := _progress(_won_first_normal())
	ReleaseLookMode.set_mode(ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT)
	for id in _yi().campaign.ids():
		assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, id)).is_false()


## 옛 저장(연 기록 전): 첫 칸을 보통으로 깼으면 그때 규칙으로 전장 통째가 열려 있었다 → 둘째 칸 어려움도 열림. 시험판 '옛 열림 기록 지우기'가 이를 되돌린다.
func test_legacy_save_opens_whole_battlefield_until_dropped() -> void:
	var first: StringName = _yi().campaign.ids()[0]
	var second: StringName = _yi().campaign.ids()[1]
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray([String(first)])}
	var lc := {}
	DifficultyUnlock.mark_legacy(lc, GameSettings.hero_cleared)
	GameSettings.level_cleared = lc
	var p := _progress(GameSettings.hero_cleared)
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, second)).is_true()  # 옛 열쇠가 전장 통째를 연다
	assert_int(DifficultyUnlock.drop_whole_open()).is_greater(0)
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, second)).is_false()
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, first)).is_true()  # 첫 칸은 이긴 기록으로 다시 센다


func test_drop_keeps_slot_keys() -> void:
	var cleared := _won_first_normal()
	var p := _progress(cleared)
	var first: StringName = _yi().campaign.ids()[0]
	assert_bool(DifficultyUnlock.is_open(_hard(), _yi(), _yi(), p, null, first)).is_true()  # 칸 열쇠가 적힘
	var before := PackedStringArray(GameSettings.level_cleared[DifficultyUnlock.OPENED]).size()
	DifficultyUnlock.drop_whole_open()
	assert_int(PackedStringArray(GameSettings.level_cleared[DifficultyUnlock.OPENED]).size()).is_equal(before)


func _select(cleared: Dictionary) -> StageSelect:
	var stages: Array[StageTheme] = []
	for h: String in ["yi_sun_sin", "sejong"]:
		for sid in (load("res://data/heroes/%s.tres" % h) as HeroData).campaign.ids():
			var st := StageTheme.new()
			st.id = sid
			st.title = String(sid)
			stages.append(st)
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var all: Array[HeroData] = [_yi()]
	sel.open(_yi(), CampaignProgress.new(stages, cleared), all)
	return sel


## 패마다: 고른 단계가 그 칸에서 닫혀 있으면 낮춰 뛴다고 센다 (첫 칸은 열림이라 아님, 둘째 칸은 보통으로).
func test_card_marked_only_where_lowered() -> void:
	var cleared := _won_first_normal()
	GameSettings.difficulty_id = &"hard"
	var sel := _select(cleared)
	assert_array(StageCardLowered.cards(sel)).is_equal([1])  # 둘째 칸(열려 있다면). 셋째 이후는 잠김이라 안 셈
	assert_int(sel.shown_level(1)).is_equal(0)
	assert_str(StageCardLowered.level_title(0)).is_equal("보통")
	assert_str(StageCardLowered.line(sel)).contains("보통으로 이기면 열림")
	assert_int(sel.shown_state(1)).is_equal(CampaignProgress.State.LOCKED)  # 닫힌 패: 잠긴 모양
	var picked := []
	sel.stage_picked.connect(func(id: StringName) -> void: picked.append(id))
	assert_bool(sel.press(1)).is_false()  # 눌러도 보통으로 조용히 시작하지 않는다
	assert_array(picked).is_empty()
	assert_bool(sel.press(0)).is_true()  # 한산(보통을 이김)은 어려움으로 열려 있다: 뛸 수 있는 패가 늘 있다
	assert_array(picked).is_equal([sel.view_hero.campaign.slots[0].id])


func test_normal_choice_marks_nothing() -> void:
	var sel := _select(_won_first_normal())
	assert_array(StageCardLowered.cards(sel)).is_empty()
	assert_str(StageCardLowered.line(sel)).is_empty()


## 단추가 구매 잠금 등으로 보통으로 보이면 패도 낮춰졌다고 하지 않는다 (단추와 같은 기준).
func test_button_normal_marks_nothing() -> void:
	GameSettings.difficulty_id = &"hard"
	ReleaseLookMode.set_mode(ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT)
	var sel := _select(_won_first_normal())
	assert_int(StageCardLowered.chosen_level(sel)).is_equal(0)
	assert_array(StageCardLowered.cards(sel)).is_empty()


func test_hint_uses_josa() -> void:
	assert_str(StageCardLowered.hint("명량", 0)).is_equal("명량을 보통으로 이기면 열림")
	assert_str(StageCardLowered.hint("한산", 0)).is_equal("한산을 보통으로 이기면 열림")
	assert_str(StageCardLowered.hint("노량도", 0)).is_equal("노량도를 보통으로 이기면 열림")


## 세 단계는 한 바퀴: 모두 열기 → 출시판처럼 (안 삼) → (삼) → 모두 열기. 켜진 동안만 표시 글.
func test_three_steps_cycle() -> void:
	GameSettings.test_open_all = true
	assert_int(ReleaseLookMode.current()).is_equal(ReleaseLookMode.Mode.OPEN_ALL)
	ReleaseLookMode.cycle()
	assert_int(ReleaseLookMode.current()).is_equal(ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT)
	assert_str(ReleaseLookMode.badge()).is_equal("출시판처럼 · 안 삼")
	ReleaseLookMode.cycle()
	assert_int(ReleaseLookMode.current()).is_equal(ReleaseLookMode.Mode.LAUNCH_BOUGHT)
	assert_str(ReleaseLookMode.badge()).is_equal("출시판처럼 · 삼")
	ReleaseLookMode.cycle()
	assert_int(ReleaseLookMode.current()).is_equal(ReleaseLookMode.Mode.OPEN_ALL)
	assert_str(ReleaseLookMode.badge()).is_empty()


func test_release_build_cannot_switch() -> void:
	HitRecordLog.force = false
	ReleaseLookMode.set_mode(ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT)
	assert_bool(PurchaseLockTest.on()).is_false()
