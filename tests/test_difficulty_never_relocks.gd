extends GdUnitTestSuite
## 한 번 열린 난이도는 다시 잠그지 않는다 (메인 2026-12-04): v05에서 2·3장이 만든 칸이 되면
## 1장만 깨서 연 어려움이 다시 닫혀 보이던 것. 새로 여는 조건(만든 칸 다 깸)은 그대로.

## load_settings가 덮는 값들 (test_save_migration과 같은 꼴로 되돌린다).
const STATE_FIELDS := [
	"skill_button_enabled", "sfx_volume", "music_volume", "haptics_enabled", "haptic_pattern", "vocals_enabled",
	"story_enabled", "difficulty_id", "show_stats", "enemy_hp_bars", "combo_text", "tutorial_enabled",
	"tutorial_seen_heroes", "coach_seen", "tips_seen", "tips_enabled", "hero_id", "stage_id", "intro_seen",
	"seen_stories", "cleared_stages", "hero_clears", "hero_cleared", "level_cleared", "stage_records",
	"heroes_all_open", "hero_unlock_seen", "hero_unlock_pending",
]

var _old_state: Dictionary = {}
var _old_path: String
var _yi: HeroData
var _sj: HeroData
var _hard: DifficultyData
var _progress: CampaignProgress


func _gs() -> GDScript:
	return GameSettings as GDScript


func before_test() -> void:
	for f in STATE_FIELDS:
		var v: Variant = _gs().get(f)
		_old_state[f] = v.duplicate() if (v is Dictionary or v is Array) else v
	_old_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	_yi = load("res://data/heroes/yi_sun_sin.tres")
	_sj = load("res://data/heroes/sejong.tres")
	_hard = DifficultyList.get_default().entry(&"hard")
	var main: Node = auto_free((load("res://scenes/main.tscn") as PackedScene).instantiate())  # 트리에 붙이지 않음
	_progress = CampaignProgress.new(main.stages, {})


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _old_path
	for f in STATE_FIELDS:
		_gs().set(f, _old_state[f])
	GameSettings.apply_audio()


func _open(h: HeroData = null) -> bool:
	var hero := h if h else _yi
	return DifficultyUnlock.is_open(_hard, hero, hero, _progress)


func _reload() -> void:
	GameSettings.save_settings()
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.load_settings()


func _write_047_save(level_cleared: Dictionary, hero_cleared: Dictionary) -> void:
	var cfg := ConfigFile.new()  # 0.4.7 저장: 연 기록 칸 없음
	cfg.set_value("game", "level_cleared", level_cleared)
	cfg.set_value("game", "hero_cleared", hero_cleared)
	cfg.save(GameSettings.settings_path)


func test_v05_counts_all_three_slots() -> void:
	assert_int(DifficultyUnlock.built_slots(_yi, _progress).size()).is_equal(3)  # 한산·명량·노량 모두 만든 칸


func test_new_save_still_needs_every_built_slot() -> void:
	DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")
	assert_bool(_open()).is_false()  # 새 저장은 규칙 그대로: 명량·노량도 보통으로
	DifficultyUnlock.mark(_yi.id, 0, &"myeongnyang_1597")
	DifficultyUnlock.mark(_yi.id, 0, &"noryang_1598")
	assert_bool(_open()).is_true()


func test_old_save_with_only_chapter_one_keeps_hard_open() -> void:
	_write_047_save({"yi_sun_sin/0": PackedStringArray(["hansan_1592"])}, {"yi_sun_sin": PackedStringArray(["hansan_1592"])})
	GameSettings.load_settings()
	assert_bool(_open()).is_true()  # 그때는 한산만 만든 칸이라 어려움이 열려 있었다


func test_old_save_stays_strict_for_progress_after_the_update() -> void:
	_write_047_save({"yi_sun_sin/0": PackedStringArray(["hansan_1592"])}, {"yi_sun_sin": PackedStringArray(["hansan_1592"])})
	GameSettings.load_settings()
	DifficultyUnlock.mark(_sj.id, 0, &"gyeongbokgung_1433")  # 불러온 뒤 처음 깬 세종 전장
	assert_bool(_open(_sj)).is_false()  # 옛 규칙은 불러올 때 깬 것만: 세종은 대마도·4군 6진도 깨야


func test_once_open_stays_open_after_save_and_reload() -> void:
	for id in [&"hansan_1592", &"myeongnyang_1597", &"noryang_1598"]:
		DifficultyUnlock.mark(_yi.id, 0, id)
	assert_bool(_open()).is_true()
	_reload()
	GameSettings.level_cleared["yi_sun_sin/0"] = PackedStringArray(["hansan_1592"])  # 기록이 줄어도 (전장이 더 생긴 것과 같은 꼴)
	assert_bool(_open()).is_true()


func test_fresh_install_win_save_reload_is_not_an_old_save() -> void:
	GameSettings.load_settings()  # 파일 없음 = 새로 깐 앱
	DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")
	assert_bool(_open()).is_false()
	_reload()  # 다음에 켤 때
	assert_bool(GameSettings.level_cleared.has(DifficultyUnlock.LEGACY)).is_false()
	assert_bool(_open()).is_false()
