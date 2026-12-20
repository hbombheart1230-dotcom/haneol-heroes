extends GdUnitTestSuite
## 외부 검토 12-19 (출시 전 저장): 임시 파일 → 확인 → 바꿔 넣기, 직전 정상본 백업, 깨지면 복구, 버전,
## 구매와 진행의 복구 정책 분리 (SafeConfig · PurchaseStore). 저장 도중 꺼짐·손상 파일을 흉내 낸다.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.full_unlocked, GameSettings.cleared_stages, GameSettings.hero_cleared,
		PurchaseStore.source, PurchaseStore.unacked]
	GameSettings.settings_path = GameSettings.test_path()
	_clean()
	GameSettings.full_unlocked = false
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.hero_cleared = {}
	PurchaseStore.source = ""
	PurchaseStore.unacked = PackedStringArray()


func after_test() -> void:
	_clean()
	GameSettings.settings_path = _old[0]
	GameSettings.full_unlocked = _old[1]
	GameSettings.cleared_stages = _old[2]
	GameSettings.hero_cleared = _old[3]
	PurchaseStore.source = _old[4]
	PurchaseStore.unacked = _old[5]


func _clean() -> void:
	SafeConfig.remove_all(GameSettings.settings_path)
	SafeConfig.remove_all(PurchaseStore.path())


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _save_progress(stages: Array) -> void:
	GameSettings.cleared_stages = PackedStringArray(stages)
	assert_int(GameSettings.save_settings()).is_equal(OK)


func _load_progress() -> PackedStringArray:
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.load_settings()
	return GameSettings.cleared_stages


# --- SafeConfig ---

func test_save_keeps_previous_good_copy_and_no_temp_file() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	assert_bool(FileAccess.file_exists(SafeConfig.backup_path(path))).is_false()  # 처음엔 직전 본이 없다
	_save_progress(["a", "b"])
	assert_bool(FileAccess.file_exists(SafeConfig.tmp_path(path))).is_false()
	var bak := ConfigFile.new()
	assert_int(bak.load(SafeConfig.backup_path(path))).is_equal(OK)
	assert_array(Array(bak.get_value("game", "cleared_stages"))).contains_exactly(["a"])
	assert_array(Array(_load_progress())).contains_exactly(["a", "b"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.OK)


func test_crash_while_writing_temp_keeps_the_old_save() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	_write(SafeConfig.tmp_path(path), "[game]\ncleared_stages=PackedStringArray(\"a\", \"b")  # 쓰다 꺼짐 (반쪽 임시 파일)
	assert_array(Array(_load_progress())).contains_exactly(["a"])
	_save_progress(["a", "c"])  # 다음 저장은 정상
	assert_array(Array(_load_progress())).contains_exactly(["a", "c"])


func test_crash_between_remove_and_rename_uses_the_checked_temp() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	DirAccess.rename_absolute(path, SafeConfig.tmp_path(path))  # 본 파일이 사라지고 확인한 임시 파일만 남음
	assert_array(Array(_load_progress())).contains_exactly(["a"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)


func test_corrupt_progress_is_restored_from_backup_and_kept_aside() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	_save_progress(["a", "b"])
	_write(path, "[game\ncleared_stages=Packed")  # 깨진 본 파일
	assert_array(Array(_load_progress())).contains_exactly(["a"])  # 직전 정상본
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)
	assert_bool(FileAccess.file_exists(SafeConfig.corrupt_path(path))).is_true()  # 깨진 것은 따로 둔다
	assert_array(Array(_load_progress())).contains_exactly(["a"])  # 저장 없이 다시 켜도 살린 것이 남는다 (본 자리로 되돌림)
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.OK)


func test_corrupt_progress_without_backup_starts_fresh_but_keeps_purchase() -> void:
	var path := GameSettings.settings_path
	GameSettings.full_unlocked = true
	_save_progress(["a"])
	_write(path, "garbage [[[")
	GameSettings.full_unlocked = false
	assert_array(Array(_load_progress())).is_empty()
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.CORRUPT)
	assert_bool(GameSettings.full_unlocked).is_true()  # 구매는 따로 저장돼 남는다


func test_truncated_but_parsable_file_is_rejected_by_checksum() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a", "b"])
	var text := FileAccess.get_file_as_string(path)
	_write(path, text.replace("\"b\"", "\"x\""))  # 문법은 맞는데 값이 바뀜
	assert_object(SafeConfig._parse(path)).is_null()
	_write(path, "garbage [[[")
	assert_object(SafeConfig._parse(path)).is_null()
	_write(path, "[meta]\nsave_version=1\n")  # 버전 칸까지만 쓰고 꺼진 파일
	assert_object(SafeConfig._parse(path)).is_null()
	_write(path, "[game]\ncleared_stages=PackedStringArray(\"a\")\n")  # 확인 글 없는 옛 저장: 본 파일은 받고 임시 파일은 안 받음
	assert_object(SafeConfig._parse(path)).is_not_null()
	assert_object(SafeConfig._parse(path, false)).is_null()
	var floats := ConfigFile.new()  # 실수 값도 저장 → 읽기 뒤 확인 글이 맞는다
	floats.set_value("records", "t", {"best": 12.3456789012345, "vol": 0.8})
	assert_int(SafeConfig.save(floats, path)).is_equal(OK)
	assert_object(SafeConfig._parse(path)).is_not_null()


func test_version_is_written() -> void:
	_save_progress(["a"])
	var cfg := ConfigFile.new()
	cfg.load(GameSettings.settings_path)
	assert_int(SaveMigration.version_of(cfg)).is_equal(SaveMigration.CURRENT)
	var st := ConfigFile.new()
	st.load(PurchaseStore.path())
	assert_int(int(st.get_value("meta", "version", 0))).is_equal(PurchaseStore.VERSION)


# --- 구매 저장 (PurchaseStore) ---

## Codex 재검토 12-20: 환불 뒤 본 파일이 깨지면 백업(환불 전)이 소유를 되살리던 것 — 백업은 토큰만 살리고 Play 조회를 기다린다.
func test_corrupt_purchase_backup_does_not_revive_a_refunded_unlock() -> void:
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	PurchaseStore.unacked = PackedStringArray(["tok"])
	_save_progress(["a"])
	GameSettings.full_unlocked = false  # 환불 (백업에는 산 상태가 남음)
	_save_progress(["a"])
	_write(PurchaseStore.path(), "broken [")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_false()
	assert_bool(PurchaseStore.needs_recheck).is_true()
	assert_array(Array(PurchaseStore.unacked)).contains_exactly(["tok"])


func test_corrupt_purchase_without_backup_is_not_trusted() -> void:
	GameSettings.full_unlocked = true
	_save_progress(["a"])
	_write(PurchaseStore.path(), "broken [")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_false()  # Play 조회가 다시 연다
	assert_bool(PurchaseStore.needs_recheck).is_true()
	assert_array(Array(GameSettings.cleared_stages)).contains_exactly(["a"])  # 진행은 그대로


func test_backup_is_used_when_restore_copy_was_interrupted() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	_save_progress(["a", "b"])
	DirAccess.rename_absolute(path, SafeConfig.corrupt_path(path))  # 깨진 본을 치운 뒤 백업을 되돌리기 전에 꺼짐
	assert_array(Array(_load_progress())).contains_exactly(["a"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)


func test_missing_progress_keeps_play_purchase() -> void:
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	PurchaseStore.unacked = PackedStringArray(["tok"])
	_save_progress(["a"])
	SafeConfig.remove_all(GameSettings.settings_path)  # 진행 파일만 없어짐
	GameSettings.full_unlocked = false
	PurchaseStore.unacked = PackedStringArray()
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_array(Array(PurchaseStore.unacked)).contains_exactly(["tok"])


func test_explicit_settings_path_has_its_own_purchase_file() -> void:
	var other := "user://test_settings_other_%d.cfg" % OS.get_process_id()
	GameSettings.full_unlocked = true
	GameSettings.save_settings(other)
	assert_bool(FileAccess.file_exists(PurchaseStore.path(other))).is_true()
	assert_bool(FileAccess.file_exists(PurchaseStore.path())).is_false()  # 기본 구매 파일은 안 건드림
	SafeConfig.remove_all(other)
	SafeConfig.remove_all(PurchaseStore.path(other))


func test_old_save_moves_full_unlocked_into_the_purchase_file() -> void:
	_write(GameSettings.settings_path, "[game]\ncleared_stages=PackedStringArray(\"a\")\n\n[store]\nfull_unlocked=true\n")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_true()  # 시험판(디버그)에서는 그대로
	assert_str(PurchaseStore.source).is_equal(PurchaseStore.SOURCE_LEGACY)
	GameSettings.save_settings()
	var cfg := ConfigFile.new()
	cfg.load(GameSettings.settings_path)
	assert_bool(cfg.has_section_key("store", "full_unlocked")).is_false()
	assert_bool(FileAccess.file_exists(PurchaseStore.path())).is_true()


func test_trial_to_release_update_trusts_only_play_ownership() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("store", "full_unlocked", true)
	PurchaseStore.load_state(legacy, true)  # 옛 시험판 저장 → 출시 판
	assert_bool(GameSettings.full_unlocked).is_false()
	for src in [PurchaseStore.SOURCE_TEST, PurchaseStore.SOURCE_LEGACY, ""]:
		GameSettings.full_unlocked = true
		PurchaseStore.source = src
		PurchaseStore.save()
		PurchaseStore.load_state(null, true)
		assert_bool(GameSettings.full_unlocked).override_failure_message("source=%s" % src).is_false()
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	PurchaseStore.save()
	PurchaseStore.load_state(null, true)
	assert_bool(GameSettings.full_unlocked).is_true()  # Play가 알려 준 구매는 그대로
