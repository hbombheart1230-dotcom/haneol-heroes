extends GdUnitTestSuite
## 어려움·지옥 여는 순서 (사용자 확정 2026-12-01, DifficultyUnlock):
## 어려움 = 그 전장의 보통 칸을 다 깸, 지옥 = 그 전장의 어려움 칸을 다 깸. 전장마다·영웅마다. 원정 규칙은 그대로.

var _old_cleared: Dictionary
var _old_hero_cleared: Dictionary
var _old_id: StringName
var _old_path: String
var _yi: HeroData
var _sj: HeroData


func before_test() -> void:
	_old_cleared = GameSettings.level_cleared
	_old_id = GameSettings.difficulty_id
	_old_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.level_cleared = {}
	_old_hero_cleared = GameSettings.hero_cleared
	GameSettings.hero_cleared = {}
	_yi = load("res://data/heroes/yi_sun_sin.tres")
	_sj = load("res://data/heroes/sejong.tres")


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old_path
	GameSettings.level_cleared = _old_cleared
	GameSettings.hero_cleared = _old_hero_cleared
	GameSettings.difficulty_id = _old_id


func _e(id: String) -> DifficultyData:
	return load("res://data/difficulty/%s.tres" % id)


## 만든 무대가 주어진 id뿐인 진행 상태 (나머지 칸은 곧 열림).
func _progress(ids: Array) -> CampaignProgress:
	var stages: Array[StageTheme] = []
	for id in ids:
		var st := StageTheme.new()
		st.id = id
		stages.append(st)
	return CampaignProgress.new(stages, {})


func _clear_all(hero: HeroData, owner: HeroData, level: int) -> void:
	for sid in owner.campaign.ids():
		DifficultyUnlock.mark(hero.id, level, sid)


func test_rules_and_hints_are_data() -> void:
	assert_int(_e("normal").opens_after_level).is_equal(-1)
	assert_int(_e("hard").opens_after_level).is_equal(0)
	assert_int(_e("hell").opens_after_level).is_equal(1)
	assert_str(_e("hard").unlock_hint).is_equal("보통으로 이긴 전장부터 열림")
	assert_str(_e("hell").unlock_hint).is_equal("어려움으로 이긴 전장부터 열림")


## 사용자 2026-12-07: N장 보통을 이기면 N장 어려움 (+ N+1장 보통은 CampaignProgress), N장 어려움을 이기면 N장 지옥.
func test_each_slot_opens_its_own_hard_and_hell() -> void:
	var ids := _yi.campaign.ids()
	assert_bool(DifficultyUnlock.is_open(_e("normal"), _yi, _yi, null)).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null)).is_false()
	DifficultyUnlock.mark(_yi.id, 0, ids[0])  # 1장 보통
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, ids[0])).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, ids[1])).is_false()  # 2장은 아직
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null)).is_true()  # 칸을 안 정하면 어느 칸이든 (단추)
	assert_bool(DifficultyUnlock.is_open(_e("hell"), _yi, _yi, null, null, ids[0])).is_false()
	DifficultyUnlock.mark(_yi.id, 1, ids[0])  # 1장 어려움
	assert_bool(DifficultyUnlock.is_open(_e("hell"), _yi, _yi, null, null, ids[0])).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hell"), _yi, _yi, null, null, ids[1])).is_false()
	DifficultyUnlock.mark(_yi.id, 0, ids[1])  # 2장 보통 → 2장 어려움만
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, ids[1])).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hell"), _yi, _yi, null, null, ids[1])).is_false()
	var stages: Array[StageTheme] = []
	for id in ids:
		var st := StageTheme.new()
		st.id = id
		stages.append(st)
	var p := CampaignProgress.new(stages, {String(_yi.id): PackedStringArray([String(ids[0])])})
	assert_int(p.state(_yi, 1)).is_equal(CampaignProgress.State.OPEN)  # 1장을 이기면 2장 보통


## 판 시작은 그 칸 기준으로 낮춘다: 1장에서만 어려움이 열렸으면 2장은 보통으로.
func test_run_start_falls_back_per_slot() -> void:
	var ids := _yi.campaign.ids()
	DifficultyUnlock.mark(_yi.id, 0, ids[0])
	assert_str(DifficultyUnlock.effective_id(&"hard", _yi, _yi, null, null, ids[0])).is_equal("hard")
	assert_str(DifficultyUnlock.effective_id(&"hard", _yi, _yi, null, null, ids[1])).is_equal("normal")
	assert_str(DifficultyUnlock.effective_id(&"hell", _yi, _yi, null, null, ids[0])).is_equal("hard")


## 칸마다 규칙 전에 전장 통째로 연 기록("영웅|주인|단계")은 믿지 않는다: 이긴 칸만 (사용자 12-24).
func test_old_whole_battlefield_record_opens_only_won_slots() -> void:
	var ids := _yi.campaign.ids()
	GameSettings.level_cleared[DifficultyUnlock.OPENED] = PackedStringArray(["%s|%s|hard" % [_yi.id, _yi.id]])
	DifficultyUnlock.mark(_yi.id, 0, ids[0])
	for id in ids:
		assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, id)).is_equal(id == ids[0])
	assert_bool(DifficultyUnlock.is_open(_e("hell"), _yi, _yi, null, null, ids[0])).is_false()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _sj, null, null, _sj.campaign.ids()[0])).is_false()  # 다른 전장은 따로


## 한 번 열린 칸은 기록이 지워져도 열림 (다시 잠그지 않음).
## 칸을 정하지 않고 물어도 열린 칸마다 따로 기록한다 (기록이 나중에 줄어도 칸마다 열림).
func test_any_slot_query_records_every_open_slot() -> void:
	var ids := _yi.campaign.ids()
	DifficultyUnlock.mark(_yi.id, 0, ids[0])
	DifficultyUnlock.mark(_yi.id, 0, ids[1])
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null)).is_true()
	GameSettings.level_cleared.erase("%s/0" % _yi.id)
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, ids[0])).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, ids[1])).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, ids[2])).is_false()


func test_opened_slot_stays_open() -> void:
	var first: StringName = _yi.campaign.ids()[0]
	DifficultyUnlock.mark(_yi.id, 0, first)
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, first)).is_true()
	GameSettings.level_cleared.erase("%s/0" % _yi.id)
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null, null, first)).is_true()


func test_unlock_is_per_battlefield_and_per_hero() -> void:
	_clear_all(_yi, _yi, 0)
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _sj, null)).is_false()  # 원정 전장은 따로
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _sj, _yi, null)).is_false()  # 다른 영웅 기록은 안 셈
	_clear_all(_yi, _sj, 0)
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _sj, null)).is_true()


## 원정(다른 영웅의 전장)도 칸마다: 순신이 세종 1장을 보통으로 이기면 그 칸만 어려움 (사용자 2026-12-07, 세종 자기 기록은 안 셈).
func test_expedition_slots_follow_the_per_slot_rule() -> void:
	var sj_ids := _sj.campaign.ids()
	DifficultyUnlock.mark(_yi.id, 0, sj_ids[0])
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _sj, null, null, sj_ids[0])).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _sj, null, null, sj_ids[1])).is_false()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _sj, _sj, null, null, sj_ids[0])).is_false()  # 세종으로는 아직
	assert_str(DifficultyUnlock.effective_id(&"hell", _yi, _sj, null, null, sj_ids[0])).is_equal("hard")


func test_coming_slots_do_not_count() -> void:
	var first: StringName = _yi.campaign.ids()[0]
	var p := _progress([first])  # 1칸만 만든 상태
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, p)).is_false()
	DifficultyUnlock.mark(_yi.id, 0, _yi.campaign.ids()[1])  # 만들지 않은 칸을 이긴 기록은 안 셈
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, p, null, _yi.campaign.ids()[1])).is_false()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, p)).is_false()
	DifficultyUnlock.mark(_yi.id, 0, first)
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, p)).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, _progress([]))).is_false()  # 만든 칸이 없으면 닫힘


func test_mark_dedups_and_ignores_empty() -> void:
	assert_bool(DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")).is_true()
	assert_bool(DifficultyUnlock.mark(_yi.id, 0, &"hansan_1592")).is_false()
	assert_bool(DifficultyUnlock.mark(_yi.id, 0, &"")).is_false()
	assert_bool(DifficultyUnlock.mark(_yi.id, -1, &"x")).is_false()
	assert_int(DifficultyUnlock.cleared_at(_yi.id, 0).size()).is_equal(1)
	assert_int(DifficultyUnlock.cleared_at(_yi.id, 1).size()).is_equal(0)


func test_closed_choice_falls_back_to_highest_open() -> void:
	assert_str(DifficultyUnlock.effective_id(&"hell", _yi, _yi, null)).is_equal("normal")
	_clear_all(_yi, _yi, 0)
	assert_str(DifficultyUnlock.effective_id(&"hell", _yi, _yi, null)).is_equal("hard")
	assert_str(DifficultyUnlock.effective_id(&"hard", _yi, _yi, null)).is_equal("hard")
	assert_str(DifficultyUnlock.effective_id(&"hell", _yi, _sj, null)).is_equal("normal")  # 원정 전장은 닫힘
	assert_str(DifficultyUnlock.effective_id(&"hell", null, null, null)).is_equal("normal")


func test_button_cycles_only_open_levels_and_shows_next_lock() -> void:
	GameSettings.difficulty_id = &"normal"
	assert_str(DifficultyPick.press(_yi, _yi)).is_equal("normal")
	assert_str(DifficultyPick.next_locked(_yi, _yi, null).id).is_equal("hard")
	_clear_all(_yi, _yi, 0)
	assert_str(DifficultyPick.next_locked(_yi, _yi, null).id).is_equal("hell")
	assert_str(DifficultyPick.press(_yi, _yi)).is_equal("hard")
	assert_str(DifficultyPick.press(_yi, _yi)).is_equal("normal")  # 지옥은 닫혀 건너뜀
	_clear_all(_yi, _yi, 1)
	assert_object(DifficultyPick.next_locked(_yi, _yi, null)).is_null()


func test_win_records_level_and_saves() -> void:
	var saved := [GameSettings.hero_cleared, GameSettings.hero_clears, GameSettings.cleared_stages, GameSettings.stage_records]
	var first: StringName = _yi.campaign.ids()[0]
	RunEnd.apply(_yi, first, 5, false, 100.0, 1)  # 지면 기록 없음
	assert_int(DifficultyUnlock.cleared_at(_yi.id, 1).size()).is_equal(0)
	RunEnd.apply(_yi, first, 6, true, 200.0, 1)  # 어려움으로 이김
	assert_bool(DifficultyUnlock.cleared_at(_yi.id, 1).has(String(first))).is_true()
	assert_bool(DifficultyUnlock.cleared_at(_yi.id, 1).has(String(first))).is_true()
	assert_int(DifficultyUnlock.cleared_at(_yi.id, 2).size()).is_equal(0)  # 지옥 기록과 따로
	GameSettings.save_settings()
	GameSettings.level_cleared = {}
	GameSettings.load_settings()
	assert_bool(DifficultyUnlock.cleared_at(_yi.id, 1).has(String(first))).is_true()
	GameSettings.hero_cleared = saved[0]
	GameSettings.hero_clears = saved[1]
	GameSettings.cleared_stages = saved[2]
	GameSettings.stage_records = saved[3]


## 난이도별 기록 전의 저장: 이미 이긴 전장(hero_cleared)은 보통으로 깬 것으로 셈 — 어려움이 다시 잠기지 않음.
func test_old_save_wins_count_as_normal() -> void:
	GameSettings.hero_cleared = {String(_yi.id): PackedStringArray(_yi.campaign.ids())}
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _yi, _yi, null)).is_true()
	assert_bool(DifficultyUnlock.is_open(_e("hell"), _yi, _yi, null)).is_false()
	assert_bool(DifficultyUnlock.is_open(_e("hard"), _sj, _yi, null)).is_false()  # 다른 영웅 기록은 안 셈


func test_owner_of_finds_battlefield_owner() -> void:
	var heroes: Array = [_yi, _sj]
	assert_object(DifficultyUnlock.owner_of(heroes, _sj.campaign.ids()[0])).is_same(_sj)
	assert_object(DifficultyUnlock.owner_of(heroes, &"없는 무대")).is_null()
