extends GdUnitTestSuite
## 난이도 여는 흐름 끝에서 끝까지 (시험판 15 확인, 사용자 "나중에 넘어가는 거 잘 되는지"):
## 새 저장(all_open 꺼짐) → 순신 한산도를 보통으로 이김(실제 판 끝 기록 RunEnd.record) → 어려움 열림·단추 순환·안내 줄
## → 어려움으로 이김 → 지옥 열림. 다른 영웅·다른 전장은 닫힌 채, 저장하고 다시 읽어도 그대로.
## main.tscn은 트리에 넣지 않고 만들기만 한다 (영웅·무대 목록, 판 끝 기록에 쓰는 player·run_config).

var _saved := []
var _old_path: String
var _m: Node
var _yi: HeroData
var _gw: HeroData
var _sj: HeroData


func before_test() -> void:
	_saved = [GameSettings.level_cleared, GameSettings.hero_cleared, GameSettings.hero_clears,
		GameSettings.cleared_stages, GameSettings.stage_records, GameSettings.difficulty_id,
		GameSettings.heroes_all_open, GameSettings.hero_unlock_seen, GameSettings.hero_unlock_pending,
		GameSettings.lesson_heroes, GameSettings.lesson_skip_wins, GameSettings.stage_id,
		GameSettings.stage_picked, GameSettings.hero_stages, GameSettings.hero_id]
	_old_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	# 새 저장: 기록 없음, 보통 고름
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.hero_clears = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.stage_records = {}
	GameSettings.difficulty_id = &"normal"
	GameSettings.hero_unlock_seen = PackedStringArray()
	GameSettings.hero_unlock_pending = ""
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.lesson_skip_wins = PackedStringArray()
	GameSettings.hero_stages = {}
	GameSettings.load_settings()  # 파일 없음 = 처음 깐 앱 (heroes_all_open 꺼짐)
	HeroUnlock.rules_override = null
	_m = auto_free((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_yi = _hero("yi_sun_sin")
	_gw = _hero("gwanggaeto")
	_sj = _hero("sejong")


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _old_path
	GameSettings.level_cleared = _saved[0]
	GameSettings.hero_cleared = _saved[1]
	GameSettings.hero_clears = _saved[2]
	GameSettings.cleared_stages = _saved[3]
	GameSettings.stage_records = _saved[4]
	GameSettings.difficulty_id = _saved[5]
	GameSettings.heroes_all_open = _saved[6]
	GameSettings.hero_unlock_seen = _saved[7]
	GameSettings.hero_unlock_pending = _saved[8]
	GameSettings.lesson_heroes = _saved[9]
	GameSettings.lesson_skip_wins = _saved[10]
	GameSettings.stage_id = _saved[11]
	GameSettings.stage_picked = _saved[12]
	GameSettings.hero_stages = _saved[13]
	GameSettings.hero_id = _saved[14]
	HeroUnlock.rules_override = null


func _hero(id: String) -> HeroData:
	for h in _m.heroes:
		if String(h.id) == id:
			return h
	return null


func _e(id: String) -> DifficultyData:
	return DifficultyList.get_default().entry(StringName(id))


## 전장 목록이 받는 진행 상태 (main과 같이: 만든 무대 + 영웅별 이긴 기록).
func _progress() -> CampaignProgress:
	return CampaignProgress.new(_m.stages, GameSettings.hero_cleared)


func _open(id: String, hero: HeroData, owner: HeroData) -> bool:
	return DifficultyUnlock.is_open(_e(id), hero, owner, _progress())


## 전장 고르기의 난이도 단추를 누름 (StageSelect.press(-4) → DifficultyPick.press).
func _press(hero: HeroData, owner: HeroData) -> StringName:
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(1080, 1920)
	sel.open(hero, _progress(), _m.heroes)
	sel.view_hero = owner
	sel.press(-4)
	return GameSettings.difficulty_id


## 판 하나를 이기고 실제 판 끝 기록을 탄다. 난이도는 main처럼 고른 값에서 이번 전장에 열린 것 (RunPick).
func _win(hero: HeroData, stage_id: StringName) -> int:
	_m.player.hero = hero
	GameSettings.stage_id = stage_id
	GameSettings.stage_picked = true
	var rc: RunConfig = _m.run_config.duplicate()
	for st: StageTheme in _m.stages:
		if st.id == stage_id:
			rc.stage = st
	rc.difficulty_level = DifficultyList.get_default().level_of(RunPick.open_difficulty_id(_m))
	_m.run_config = rc
	_m.progress = RunProgress.new(rc)
	_m.state = GameState.new(60.0)
	_m.state.elapsed = 120.0
	RunEnd.record(_m, true)
	return rc.difficulty_level


func test_full_unlock_flow_from_fresh_save() -> void:
	assert_bool(DifficultyList.get_default().all_open).is_false()
	var first: StringName = _yi.campaign.ids()[0]
	assert_str(String(first)).is_equal("hansan_1592")
	# 새 저장: 보통만, 단추는 보통 그대로, 안내 줄은 어려움 조건
	assert_bool(_open("normal", _yi, _yi)).is_true()
	assert_bool(_open("hard", _yi, _yi)).is_false()
	assert_bool(_open("hell", _yi, _yi)).is_false()
	assert_str(_press(_yi, _yi)).is_equal("normal")
	var lock := DifficultyPick.next_locked(_yi, _yi, _progress())
	assert_str(lock.id).is_equal("hard")
	assert_str(lock.unlock_hint).is_equal("보통을 다 깨면 열림")
	# 1. 보통으로 이김 → 어려움 열림 (만든 칸이 1칸뿐: 명량·노량은 곧 열림이라 세지 않음)
	assert_int(_win(_yi, first)).is_equal(0)
	assert_int(_progress().state(_yi, 1)).is_equal(CampaignProgress.State.COMING)
	assert_bool(DifficultyUnlock.cleared_at(_yi.id, 0).has(String(first))).is_true()
	assert_bool(_open("hard", _yi, _yi)).is_true()
	assert_bool(_open("hell", _yi, _yi)).is_false()
	lock = DifficultyPick.next_locked(_yi, _yi, _progress())
	assert_str(lock.id).is_equal("hell")
	assert_str(lock.unlock_hint).is_equal("어려움을 다 깨면 열림")
	assert_str(_press(_yi, _yi)).is_equal("hard")
	assert_str(_press(_yi, _yi)).is_equal("normal")  # 지옥은 닫혀 건너뜀
	assert_str(_press(_yi, _yi)).is_equal("hard")
	# 2. 어려움으로 이김 → 지옥 열림, 단추는 셋을 돈다, 안내 줄 없음
	assert_int(_win(_yi, first)).is_equal(1)
	assert_bool(DifficultyUnlock.cleared_at(_yi.id, 1).has(String(first))).is_true()
	assert_bool(_open("hell", _yi, _yi)).is_true()
	assert_object(DifficultyPick.next_locked(_yi, _yi, _progress())).is_null()
	assert_str(_press(_yi, _yi)).is_equal("hell")
	assert_str(_press(_yi, _yi)).is_equal("normal")
	assert_str(_press(_yi, _yi)).is_equal("hard")
	assert_str(_press(_yi, _yi)).is_equal("hell")
	assert_int(_win(_yi, first)).is_equal(2)  # 지옥으로 고른 값이 판에 닿는다
	# 3. 다른 영웅·다른 전장은 닫힌 채
	_assert_others_locked()
	# 4. 저장하고 다시 읽어도 그대로
	GameSettings.save_settings()
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.difficulty_id = &"normal"
	assert_bool(_open("hard", _yi, _yi)).is_false()  # 메모리를 비우면 닫힘 (다시 읽기가 진짜로 확인되게)
	GameSettings.load_settings()
	assert_str(GameSettings.difficulty_id).is_equal("hell")
	assert_bool(_open("hard", _yi, _yi)).is_true()
	assert_bool(_open("hell", _yi, _yi)).is_true()
	assert_object(DifficultyPick.next_locked(_yi, _yi, _progress())).is_null()
	_assert_others_locked()


func _assert_others_locked() -> void:
	var first: StringName = _yi.campaign.ids()[0]
	# 다른 영웅의 자기 전장
	for h in [_gw, _sj, _hero("shin_saimdang")]:
		assert_bool(_open("hard", h, h)).override_failure_message("%s 어려움" % h.id).is_false()
		assert_str(DifficultyPick.next_locked(h, h, _progress()).id).is_equal("hard")
	# 순신의 원정 전장 (세종 경복궁)
	assert_bool(_open("hard", _yi, _sj)).is_false()
	assert_str(DifficultyUnlock.effective_id(&"hell", _yi, _sj, _progress())).is_equal("normal")
	# 다른 영웅이 순신 전장으로 원정 와도 순신 기록은 안 셈
	assert_bool(_open("hard", _gw, _yi)).is_false()
	# 순신의 다른 칸(명량·노량)은 만들지 않아 기록도 없음
	for i in range(1, _yi.campaign.ids().size()):
		assert_bool(DifficultyUnlock.cleared_at(_yi.id, 0).has(String(_yi.campaign.ids()[i]))).is_false()
	assert_bool(DifficultyUnlock.cleared_at(_gw.id, 0).has(String(first))).is_false()
