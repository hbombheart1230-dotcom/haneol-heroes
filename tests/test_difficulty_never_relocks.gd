extends GdUnitTestSuite
## 한 번 열린 난이도는 다시 잠그지 않는다 (메인 2026-12-04): v05에서 2·3장이 만든 칸이 되면
## 1장만 깨서 연 어려움이 다시 닫혀 보이던 것. 이긴 칸만 — 옛 '전장 통째' 열림은 믿지 않는다 (사용자 12-24, test_legacy_open_28).

## load_settings가 덮는 값들 (test_save_migration과 같은 꼴로 되돌린다).
const STATE_FIELDS := [
	"skill_button_enabled", "sfx_volume", "music_volume", "haptics_enabled", "vocals_enabled",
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
	GameSettings.remove_save_files()
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	_yi = load("res://data/heroes/yi_sun_sin.tres")
	_sj = load("res://data/heroes/sejong.tres")
	_hard = DifficultyList.get_default().entry(&"hard")
	var main: Node = auto_free((load("res://scenes/main.tscn") as PackedScene).instantiate())  # 트리에 붙이지 않음
	_progress = CampaignProgress.new(main.stages, {})


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old_path
	for f in STATE_FIELDS:
		_gs().set(f, _old_state[f])
	GameSettings.apply_audio()


func _open_at(stage_id: StringName) -> bool:
	return DifficultyUnlock.is_open(_hard, _yi, _yi, _progress, null, stage_id)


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
	cfg.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "stage_records", {})
	cfg.set_value("game", "level_cleared", level_cleared)
	cfg.set_value("game", "hero_cleared", hero_cleared)
	cfg.save(GameSettings.settings_path)


func test_v05_counts_all_three_slots() -> void:
	assert_int(DifficultyUnlock.built_slots(_yi, _progress).size()).is_equal(3)  # 한산·명량·노량 모두 만든 칸


## 사용자 2026-12-07: 칸마다 — 한산 보통을 이기면 한산 어려움만 (명량·노량은 그 칸을 이겨야).
func test_new_save_opens_hard_per_won_slot() -> void:
	DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")
	assert_bool(_open_at(&"hansan_1592")).is_true()
	assert_bool(_open_at(&"myeongnyang_1597")).is_false()
	DifficultyUnlock.mark(_yi.id, 0, &"myeongnyang_1597")
	assert_bool(_open_at(&"myeongnyang_1597")).is_true()
	assert_bool(_open_at(&"noryang_1598")).is_false()


func test_old_save_with_only_chapter_one_keeps_hard_open() -> void:
	_write_047_save({"yi_sun_sin/0": PackedStringArray(["hansan_1592"])}, {"yi_sun_sin": PackedStringArray(["hansan_1592"])})
	GameSettings.load_settings()
	assert_bool(_open()).is_true()
	assert_bool(_open_at(&"hansan_1592")).is_true()  # 이긴 칸은 그대로
	for id in [&"myeongnyang_1597", &"noryang_1598"]:
		assert_bool(_open_at(id)).is_false()  # 안 이긴 칸은 새 저장과 같이 닫힘


func test_old_save_keeps_its_slots_and_new_wins_open_their_own() -> void:
	_write_047_save({"yi_sun_sin/0": PackedStringArray(["hansan_1592"])}, {"yi_sun_sin": PackedStringArray(["hansan_1592"])})
	GameSettings.load_settings()
	assert_bool(_open_at(&"hansan_1592")).is_true()
	DifficultyUnlock.mark(_sj.id, 0, &"gyeongbokgung_1433")  # 불러온 뒤 처음 깬 세종 전장
	assert_bool(DifficultyUnlock.is_open(_hard, _sj, _sj, _progress, null, &"gyeongbokgung_1433")).is_true()
	for id in _sj.campaign.ids():
		if id != &"gyeongbokgung_1433":
			assert_bool(DifficultyUnlock.is_open(_hard, _sj, _sj, _progress, null, id)).is_false()  # 안 이긴 칸은 닫힘


## 칸마다 규칙 전에 전장 통째로 열어 둔 저장(18.2까지의 "영웅|주인|단계")은 이긴 칸 없이는 아무것도 열지 않는다.
func test_whole_battlefield_open_record_opens_nothing() -> void:
	GameSettings.level_cleared[DifficultyUnlock.OPENED] = PackedStringArray(["yi_sun_sin|yi_sun_sin|hard"])
	_reload()
	for id in [&"hansan_1592", &"myeongnyang_1597", &"noryang_1598"]:
		assert_bool(_open_at(id)).is_false()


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
	assert_bool(_open_at(&"myeongnyang_1597")).is_false()
	_reload()  # 다음에 켤 때
	assert_bool(GameSettings.level_cleared.has(DifficultyUnlock.LEGACY)).is_false()
	assert_bool(_open_at(&"myeongnyang_1597")).is_false()  # 옛 저장으로 읽혀 더 열리지 않음
	assert_bool(_open_at(&"hansan_1592")).is_true()
