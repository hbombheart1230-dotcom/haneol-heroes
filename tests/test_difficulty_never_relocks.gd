extends GdUnitTestSuite
## 한 번 열린 난이도는 다시 잠그지 않는다 (메인 2026-12-04): v05에서 2·3장이 만든 칸이 되면
## 1장만 깨서 연 어려움이 다시 닫혀 보이던 것. 새로 여는 조건(만든 칸 다 깸)은 그대로.

var _saved: Array = []
var _yi: HeroData
var _hard: DifficultyData
var _progress: CampaignProgress


func before_test() -> void:
	_saved = [GameSettings.level_cleared, GameSettings.hero_cleared, GameSettings.settings_path,
		GameSettings.heroes_all_open, GameSettings.hero_unlock_seen, GameSettings.hero_unlock_pending]
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	_yi = load("res://data/heroes/yi_sun_sin.tres")
	_hard = DifficultyList.get_default().entry(&"hard")
	var main: Node = auto_free((load("res://scenes/main.tscn") as PackedScene).instantiate())  # 트리에 붙이지 않음
	_progress = CampaignProgress.new(main.stages, {})


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.level_cleared = _saved[0]
	GameSettings.hero_cleared = _saved[1]
	GameSettings.settings_path = _saved[2]
	GameSettings.heroes_all_open = _saved[3]
	GameSettings.hero_unlock_seen = _saved[4]
	GameSettings.hero_unlock_pending = _saved[5]


func _open() -> bool:
	return DifficultyUnlock.is_open(_hard, _yi, _yi, _progress)


func test_v05_counts_all_three_slots() -> void:
	assert_int(DifficultyUnlock.built_slots(_yi, _progress).size()).is_equal(3)  # 한산·명량·노량 모두 만든 칸


func test_new_save_still_needs_every_built_slot() -> void:
	DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")
	assert_bool(_open()).is_false()  # 새 저장은 규칙 그대로: 명량·노량도 보통으로
	DifficultyUnlock.mark(_yi.id, 0, &"myeongnyang_1597")
	DifficultyUnlock.mark(_yi.id, 0, &"noryang_1598")
	assert_bool(_open()).is_true()


func test_old_save_with_only_chapter_one_keeps_hard_open() -> void:
	var cfg := ConfigFile.new()  # 0.4.7 저장: 연 기록 칸 없음, 한산만 보통으로 깸 (그때는 첫 칸만 만든 칸이라 어려움이 열려 있었다)
	cfg.set_value("game", "level_cleared", {"yi_sun_sin/0": PackedStringArray(["hansan_1592"])})
	cfg.set_value("game", "hero_cleared", {"yi_sun_sin": PackedStringArray(["hansan_1592"])})
	cfg.save(GameSettings.settings_path)
	GameSettings.load_settings()
	assert_bool(_open()).is_true()


func test_once_open_stays_open_after_save_and_reload() -> void:
	for id in [&"hansan_1592", &"myeongnyang_1597", &"noryang_1598"]:
		DifficultyUnlock.mark(_yi.id, 0, id)
	assert_bool(_open()).is_true()
	GameSettings.save_settings()
	GameSettings.level_cleared = {}
	GameSettings.load_settings()
	GameSettings.level_cleared["yi_sun_sin/0"] = PackedStringArray(["hansan_1592"])  # 기록이 줄어도 (전장이 더 생긴 것과 같은 꼴)
	assert_bool(_open()).is_true()


func test_fresh_install_is_not_treated_as_old_save() -> void:
	GameSettings.load_settings()  # 파일 없음
	assert_bool(GameSettings.level_cleared.has(DifficultyUnlock.LEGACY)).is_false()
	DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")
	assert_bool(_open()).is_false()
