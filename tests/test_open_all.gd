extends GdUnitTestSuite
## 시험판 '모두 열기' (OpenAll, 사용자 2026-12-08): 켜면 영웅·전장·난이도가 다 열려 보이고, 끄면 기록대로.
## 저장 기록은 바뀌지 않는다. 출시 빌드(디버그 아님 — headless도 같은 조건)에서는 켜 둔 값이 있어도 아무것도 안 열린다.

var heroes: Array = []
var stages: Array = []
var _saved := []


func before_test() -> void:
	_saved = [GameSettings.heroes_all_open, GameSettings.hero_cleared, GameSettings.level_cleared,
		GameSettings.test_open_all, HitRecordLog.force, GameSettings.settings_path, GameSettings.hero_unlock_pending]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.heroes_all_open = false  # 새로 깐 앱: 순신만 열림
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	GameSettings.test_open_all = false
	PurchaseLockTest.clear()
	GameSettings.hero_unlock_pending = ""
	HitRecordLog.force = false
	HeroUnlock.rules_override = LockRig.ordered()
	var m: Node = auto_free((load("res://scenes/main.tscn") as PackedScene).instantiate())
	heroes = m.heroes
	stages = m.stages


func after_test() -> void:
	PurchaseLockTest.clear()
	HeroUnlock.rules_override = null
	GameSettings.remove_save_files()
	GameSettings.heroes_all_open = _saved[0]
	GameSettings.hero_cleared = _saved[1]
	GameSettings.level_cleared = _saved[2]
	GameSettings.test_open_all = _saved[3]
	HitRecordLog.force = _saved[4]
	GameSettings.settings_path = _saved[5]
	GameSettings.hero_unlock_pending = _saved[6]


func _h(id: String) -> HeroData:
	for h in heroes:
		if String(h.id) == id:
			return h
	return null


func _progress() -> CampaignProgress:
	var typed: Array[StageTheme] = []
	typed.assign(stages)
	return CampaignProgress.new(typed, GameSettings.hero_cleared)


## 보이는 열림 한 벌: 열린 영웅 수, 순신 둘째 칸 상태, 원정, 순신 첫 전장 지옥.
func _seen() -> Array:
	var yi := _h("yi_sun_sin")
	var hell := DifficultyList.get_default().entry(&"hell")
	return [HeroUnlock.open_heroes(heroes).size(), _progress().state(yi, 1), _progress().expedition_open(yi),
		DifficultyUnlock.is_open(hell, yi, yi, _progress()), DifficultyList.get_default().is_open(hell)]


func test_on_opens_everything_and_off_restores() -> void:
	HitRecordLog.force = true  # 시험판
	var before := _seen()
	assert_int(before[0]).is_equal(1)
	assert_int(before[1]).is_equal(CampaignProgress.State.LOCKED)
	assert_bool(before[3]).is_false()
	GameSettings.test_open_all = true
	var on := _seen()
	assert_int(on[0]).is_equal(heroes.filter(func(h: HeroData) -> bool: return h.playable).size())
	assert_int(on[1]).is_equal(CampaignProgress.State.OPEN)
	assert_bool(on[2]).is_true()
	assert_bool(on[3]).is_true()
	assert_bool(on[4]).is_true()
	for h in heroes:
		var hd := h as HeroData
		for i in hd.campaign.slots.size():
			var s := _progress().state(hd, i)
			assert_bool(s == CampaignProgress.State.OPEN or s == CampaignProgress.State.COMING).override_failure_message(
				"%s %d" % [hd.id, i]).is_true()  # 만든 칸은 모두 열림 (아직 없는 무대만 곧 열림)
	GameSettings.test_open_all = false
	assert_array(_seen()).is_equal(before)


func test_records_are_not_touched() -> void:
	HitRecordLog.force = true
	GameSettings.test_open_all = true
	_seen()
	assert_dict(GameSettings.level_cleared).is_empty()  # 연 단계 기록(~opened)을 남기지 않는다
	assert_bool(HeroUnlock.after_record(PackedStringArray(["yi_sun_sin"]), heroes) == null).is_true()
	assert_bool(GameSettings.heroes_all_open).is_false()  # 넷 다 열림을 저장에 굳히지 않는다
	assert_str(GameSettings.hero_unlock_pending).is_empty()


func test_release_build_ignores_saved_switch() -> void:
	GameSettings.test_open_all = true  # 시험판에서 켠 저장을 그대로 출시판이 읽어도
	HitRecordLog.force = false  # headless = 디버그 빌드 아님과 같은 조건
	if HitRecordLog.enabled():
		return  # 화면 있는 디버그 실행(편집기)은 출시와 다른 조건이라 볼 수 없다 — CI(headless)에서 본다
	assert_bool(OpenAll.on()).is_false()
	var seen := _seen()
	assert_int(seen[0]).is_equal(1)
	assert_int(seen[1]).is_equal(CampaignProgress.State.LOCKED)
	assert_bool(seen[3]).is_false()


func test_saved_and_loaded() -> void:
	GameSettings.test_open_all = true
	GameSettings.save_settings()
	GameSettings.test_open_all = false
	GameSettings.load_settings()
	assert_bool(GameSettings.test_open_all).is_true()


## 시험 화면 첫 줄 (12-15 맞은 까닭 줄을 빼서 둘째 → 첫째): 누르면 켬/끔. 출시 빌드에서는 시험 화면(단추)이 없다 (test_hit_record가 단추를 본다).
func test_screen_row_toggles() -> void:
	HitRecordLog.force = true
	var s: TestSettingsScreen = auto_free(TestSettingsScreen.new())
	add_child(s)
	s.size = Vector2(720, 1280)
	assert_str(s.label_of(0)).is_equal("열림")
	assert_str(s.value_of(0)).is_equal("깬 만큼 (예전 기본)")  # 둘 다 끔 = 예전 기본(기록만 보고 사야 하는 것도 열림) — 있는 그대로 적는다 (12-23 검토)
	s.press(0)
	assert_bool(GameSettings.test_open_all).is_true()
	assert_str(s.value_of(0)).is_equal("모두 열기")
	assert_float(s.row_rect(s.row_count() - 1).end.y).is_less_equal(s.close_rect().position.y)
	s.press(0)  # 모두 열기 → 출시판처럼 (안 삼)
	assert_bool(GameSettings.test_open_all).is_false()
	assert_bool(PurchaseLockTest.on()).is_true()
	assert_str(s.value_of(0)).is_equal("출시판처럼 (안 삼)")
	s.press(0)  # → 출시판처럼 (삼)
	assert_bool(PurchaseLockTest.bought()).is_true()
	assert_str(s.value_of(0)).is_equal("출시판처럼 (삼)")
	s.press(0)  # → 모두 열기 (잠금은 꺼짐)
	assert_bool(PurchaseLockTest.on()).is_false()
	assert_bool(GameSettings.test_open_all).is_true()
