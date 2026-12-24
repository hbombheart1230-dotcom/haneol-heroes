extends GdUnitTestSuite
## 옛 열림 기록 지우기 (DifficultyUnlock.drop_whole_open, 12-23 독립 검토): 옛 저장 여러 꼴에서 지우기 전과 뒤에
## 실제로 이긴 칸의 다음 단계는 모두 열린 채이고, 안 이긴 칸만 닫히는지. 저장 사본 (SaveBackup), 시험 화면 열림 줄의 네 모습.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.level_cleared, GameSettings.hero_cleared, GameSettings.test_open_all, HitRecordLog.force]
	HitRecordLog.force = true
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	PurchaseLockTest.clear()
	FullUnlock.rules_override = null


func after_test() -> void:
	SaveBackup.remove(GameSettings.settings_path)
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old[0]
	GameSettings.level_cleared = _old[1]
	GameSettings.hero_cleared = _old[2]
	GameSettings.test_open_all = _old[3]
	HitRecordLog.force = _old[4]


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _diff(id: String) -> DifficultyData:
	return DifficultyList.get_default().entry(StringName(id))


## 옛 저장을 12-04~12-24 판이 불러온 것처럼 (그때 적던 ~legacy·전장 통째 열쇠까지) 만든다.
func _load_old(level_cleared: Dictionary, hero_cleared: Dictionary) -> void:
	GameSettings.hero_cleared = hero_cleared
	var lc := level_cleared.duplicate(true)
	var snap := PackedStringArray()
	for h: String in hero_cleared:
		for id in PackedStringArray(hero_cleared[h]):
			snap.append("%s/0/%s" % [h, id])
	lc[DifficultyUnlock.LEGACY] = snap
	lc[DifficultyUnlock.OPENED] = PackedStringArray(["yi_sun_sin|yi_sun_sin|hard", "yi_sun_sin|sejong|hard"])
	GameSettings.level_cleared = lc


## 영웅 yi가 owner 전장의 각 칸에서 어려움·지옥이 열렸나 (칸을 정해서 물음).
func _open_map(owner: HeroData) -> Dictionary:
	var out := {}
	for lv in ["hard", "hell"]:
		for sid in owner.campaign.ids():
			out["%s/%s" % [lv, sid]] = DifficultyUnlock.is_open(_diff(lv), _hero("yi_sun_sin"), owner, null, null, sid)
	return out


## 이긴 기록으로 셈한 '꼭 열려야 하는 칸' (지우기 뒤 기준, 옛 열쇠 없이).
func _must_open(owner: HeroData) -> Dictionary:
	var out := {}
	for lv in ["hard", "hell"]:
		var need: int = _diff(lv).opens_after_level
		for sid in owner.campaign.ids():
			out["%s/%s" % [lv, sid]] = DifficultyUnlock.cleared_at(&"yi_sun_sin", need).has(String(sid))
	return out


func _check_shape(owner: HeroData) -> void:
	var before := _open_map(owner)
	var must := _must_open(owner)
	for k in must:
		if must[k]:
			assert_bool(before[k]).override_failure_message("지우기 전부터 닫힘 " + k).is_true()
	DifficultyUnlock.drop_whole_open()
	var after := _open_map(owner)
	for k in must:
		assert_bool(after[k]).override_failure_message("지운 뒤 이긴 칸이 닫힘/안 이긴 칸이 열림 " + k).is_equal(must[k])


func test_only_normal_won() -> void:
	var ids := _hero("yi_sun_sin").campaign.ids()
	_load_old({}, {"yi_sun_sin": PackedStringArray([String(ids[0]), String(ids[1])])})
	_check_shape(_hero("yi_sun_sin"))


func test_won_through_hard() -> void:
	var ids := _hero("yi_sun_sin").campaign.ids()
	var a := PackedStringArray([String(ids[0]), String(ids[1])])
	_load_old({"yi_sun_sin/0": a, "yi_sun_sin/1": PackedStringArray([String(ids[0])])}, {"yi_sun_sin": a})
	_check_shape(_hero("yi_sun_sin"))


## 난이도별 기록이 생기기 전의 저장: hero_cleared만 (한산·명량 등 전장 전체를 이겼다고만 적힘).
func test_before_per_level_records() -> void:
	_load_old({}, {"yi_sun_sin": PackedStringArray(_hero("yi_sun_sin").campaign.ids())})
	_check_shape(_hero("yi_sun_sin"))


func test_expedition_record() -> void:
	var sj := _hero("sejong")
	_load_old({"yi_sun_sin/0": PackedStringArray([String(sj.campaign.ids()[0])])}, {})
	_check_shape(sj)


func test_only_first_slot_won_second_closes() -> void:
	var ids := _hero("yi_sun_sin").campaign.ids()
	_load_old({}, {"yi_sun_sin": PackedStringArray([String(ids[0])])})
	var owner := _hero("yi_sun_sin")
	assert_bool(DifficultyUnlock.is_open(_diff("hard"), owner, owner, null, null, ids[1])).is_false()  # 옛 통째 열쇠는 믿지 않는다 (12-24)
	DifficultyUnlock.drop_whole_open()
	assert_bool(DifficultyUnlock.is_open(_diff("hard"), owner, owner, null, null, ids[0])).is_true()
	assert_bool(DifficultyUnlock.is_open(_diff("hard"), owner, owner, null, null, ids[1])).is_false()


func test_save_copy_made_once() -> void:
	GameSettings.level_cleared = {"yi_sun_sin/0": PackedStringArray(["a"])}
	GameSettings.save_settings()
	assert_bool(SaveBackup.make(GameSettings.settings_path)).is_true()
	assert_bool(FileAccess.file_exists(SaveBackup.path_of(GameSettings.settings_path))).is_true()
	GameSettings.level_cleared = {}
	GameSettings.save_settings()
	assert_bool(SaveBackup.make(GameSettings.settings_path)).is_false()  # 처음 사본을 덮지 않는다


func test_no_save_file_no_copy() -> void:
	assert_bool(SaveBackup.make(GameSettings.settings_path)).is_false()


## 둘 다 끈 모습은 '삼'이 아니라 그대로 적고, 눌러 가는 차례에서 아무것도 빠지지 않는다.
func test_recorded_state_is_named_and_cycle_skips_nothing() -> void:
	GameSettings.test_open_all = false
	assert_int(ReleaseLookMode.current()).is_equal(ReleaseLookMode.Mode.RECORDED)
	assert_str(ReleaseLookMode.text()).is_equal("깬 만큼 (예전 기본)")
	var seen: Array[int] = []
	for i in 5:
		ReleaseLookMode.cycle()
		seen.append(ReleaseLookMode.current())
	assert_array(seen).is_equal([ReleaseLookMode.Mode.OPEN_ALL, ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT,
			ReleaseLookMode.Mode.LAUNCH_BOUGHT, ReleaseLookMode.Mode.OPEN_ALL, ReleaseLookMode.Mode.LAUNCH_NOT_BOUGHT])


## 단추(press 1): 사본은 지우기 전 디스크 파일 그대로 (메모리 값으로 덮어 쓴 것이 아님), 지운 뒤 저장은 바뀐다.
func test_press_clear_copies_disk_file_before_saving() -> void:
	var ids := _hero("yi_sun_sin").campaign.ids()
	_load_old({}, {"yi_sun_sin": PackedStringArray([String(ids[0])])})
	GameSettings.save_settings()
	var disk_before := FileAccess.get_file_as_string(GameSettings.settings_path)
	GameSettings.level_cleared["~marker_only_in_memory"] = PackedStringArray(["x"])  # 디스크에 없는 메모리 값
	var s: TestSettingsScreen = auto_free(TestSettingsScreen.new())
	add_child(s)
	s.press(1)
	var copy := SaveBackup.path_of(GameSettings.settings_path)
	assert_bool(FileAccess.file_exists(copy)).is_true()
	assert_str(FileAccess.get_file_as_string(copy)).is_equal(disk_before)
	assert_str(FileAccess.get_file_as_string(copy)).not_contains("marker_only_in_memory")
	assert_str(FileAccess.get_file_as_string(GameSettings.settings_path)).is_not_equal(disk_before)


func test_ensure_is_true_without_source_and_false_on_copy_failure() -> void:
	assert_bool(SaveBackup.ensure(GameSettings.settings_path)).is_true()  # 파일 없음: 잃을 것 없음
	assert_bool(SaveBackup.ensure("user://no_such_dir_xyz/none.cfg")).is_true()
	assert_bool(FileAccess.file_exists(SaveBackup.path_of("user://no_such_dir_xyz/none.cfg"))).is_false()
