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
	PurchaseStore.needs_recheck = false


func after_test() -> void:
	_clean()
	GameSettings.settings_path = _old[0]
	GameSettings.full_unlocked = _old[1]
	GameSettings.cleared_stages = _old[2]
	GameSettings.hero_cleared = _old[3]
	PurchaseStore.source = _old[4]
	PurchaseStore.unacked = _old[5]


func _clean() -> void:
	var p := GameSettings.settings_path
	if DirAccess.dir_exists_absolute(p):
		DirAccess.remove_absolute(p)
	GameSettings.remove_save_files()
	GameSettings.save_blocked = false


## 출시 판으로 구매 파일을 읽는다 (읽은 소유).
func _store_load(legacy: ConfigFile) -> bool:
	return PurchaseStore.load_state(GameSettings.settings_path, legacy, GameSettings.full_unlocked, true)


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
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_TMP)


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
	_write(path, "[game]\ncleared_stages=PackedStringArray(\"a\")\nhero_clears={}\nstage_records={}\n")  # 확인 글 없는 옛 저장: 본 파일은 받고 임시 파일은 안 받음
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
	st.load(PurchaseStore.path(GameSettings.settings_path))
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
	_write(PurchaseStore.path(GameSettings.settings_path), "broken [")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_false()
	assert_bool(PurchaseStore.needs_recheck).is_true()
	assert_array(Array(PurchaseStore.unacked)).contains_exactly(["tok"])


func test_corrupt_purchase_without_backup_is_not_trusted() -> void:
	GameSettings.full_unlocked = true
	_save_progress(["a"])
	_write(PurchaseStore.path(GameSettings.settings_path), "broken [")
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
	assert_bool(FileAccess.file_exists(PurchaseStore.path(GameSettings.settings_path))).is_false()  # 기본 구매 파일은 안 건드림
	SafeConfig.remove_all(other)
	SafeConfig.remove_all(PurchaseStore.path(other))


func test_old_save_moves_full_unlocked_into_the_purchase_file() -> void:
	_write(GameSettings.settings_path, "[game]\ncleared_stages=PackedStringArray(\"a\")\nhero_clears={}\nstage_records={}\n\n[store]\nfull_unlocked=true\n")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_true()  # 시험판(디버그)에서는 그대로
	assert_str(PurchaseStore.source).is_equal(PurchaseStore.SOURCE_LEGACY)
	GameSettings.save_settings()
	var cfg := ConfigFile.new()
	cfg.load(GameSettings.settings_path)
	assert_bool(cfg.has_section_key("store", "full_unlocked")).is_false()
	assert_bool(FileAccess.file_exists(PurchaseStore.path(GameSettings.settings_path))).is_true()


func test_trial_to_release_update_trusts_only_play_ownership() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("store", "full_unlocked", true)
	assert_bool(_store_load(legacy)).is_false()  # 옛 시험판 저장 → 출시 판
	for src in [PurchaseStore.SOURCE_TEST, PurchaseStore.SOURCE_LEGACY, ""]:
		GameSettings.full_unlocked = true
		PurchaseStore.source = src
		PurchaseStore.save(GameSettings.settings_path, true)
		assert_bool(_store_load(null)).override_failure_message("source=%s" % src).is_false()
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	PurchaseStore.save(GameSettings.settings_path, true)
	assert_bool(_store_load(null)).is_true()  # Play가 알려 준 구매는 그대로


# --- Codex 20.16 검토 (12-20) ---

## 환불 뒤 구매 파일이 깨짐 → 이번에 잠금 → 저장 없이 다시 켜도 잠금 (백업이 본 파일 자리로 들어가 다시 믿기던 것).
func test_refunded_unlock_stays_locked_across_restarts_after_corruption() -> void:
	var store := PurchaseStore.path(GameSettings.settings_path)
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	_save_progress(["a"])
	GameSettings.full_unlocked = false  # 환불 (백업에는 산 상태가 남음)
	_save_progress(["a"])
	_write(store, "broken [")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_false()
	for i in 2:  # 저장 없이 다시 켬
		GameSettings.full_unlocked = true
		_load_progress()
		assert_bool(GameSettings.full_unlocked).override_failure_message("restart %d" % i).is_false()
	var main := ConfigFile.new()
	assert_int(main.load(store)).is_equal(OK)
	assert_bool(bool(main.get_value("store", "owned", true))).is_false()  # 닫은 상태를 본 파일로 썼다
	assert_bool(bool(main.get_value("store", "recheck", false))).is_true()


## 잘린 새 저장은 어디서 잘려도 받아들이지 않는다 ([meta]·확인 글을 맨 앞에 쓴다): 옛 저장으로 통과해 백업 복구를 건너뛰던 것.
func test_new_save_truncated_anywhere_is_rejected() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a", "b", "c"])
	var full := FileAccess.get_file_as_string(path)
	var lines := full.split("\n", false)
	assert_str(lines[0]).is_equal("[meta]")
	assert_bool(lines[1].begins_with("checksum=")).is_true()
	var cut_ok := 0
	for n in range(1, full.strip_edges(false, true).length()):
		_write(path, full.substr(0, n))
		if SafeConfig._parse(path) != null:
			cut_ok += 1
	assert_int(cut_ok).is_equal(0)
	_write(path, full)
	_save_progress(["a", "b", "c"])  # 이번 것은 본 파일, 지난 것은 백업
	_write(path, full.substr(0, full.length() / 2))
	assert_array(Array(_load_progress())).contains_exactly(["a", "b", "c"])  # 백업에서 살린다
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)


## 구매 저장은 GameSettings를 부르지 않는다 (서로 이름을 부르는 고리 없게).
func test_purchase_store_does_not_name_game_settings() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/store/purchase_store.gd")
	var code := PackedStringArray()
	for line in src.split("\n"):
		if not line.strip_edges().begins_with("#"):
			code.append(line)
	assert_bool("\n".join(code).contains("GameSettings")).is_false()


# --- astra 설계 검토 (12-20) ---

## 못 읽음(열기 오류)은 깨짐이 아니다: 아무것도 옮기거나 지우지 않고, 이번 실행은 저장하지 않는다.
func test_unreadable_progress_is_left_alone_and_saving_is_blocked() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	_save_progress(["a", "b"])
	DirAccess.rename_absolute(path, path + ".keep")
	DirAccess.make_dir_absolute(path)  # 열 수 없는 본 파일 (폴더)
	_load_progress()
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.IO_ERROR)
	assert_bool(GameSettings.save_blocked).is_true()
	assert_int(GameSettings.save_settings()).is_not_equal(OK)
	assert_bool(FileAccess.file_exists(SafeConfig.corrupt_path(path))).is_false()  # 치우지 않음
	assert_bool(FileAccess.file_exists(SafeConfig.backup_path(path))).is_true()  # 백업도 그대로
	DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(path + ".keep", path)
	assert_array(Array(_load_progress())).contains_exactly(["a", "b"])  # 다음 실행에 그대로 읽힘
	assert_bool(GameSettings.save_blocked).is_false()


## 본 파일만 없어지고 백업이 멀쩡하면 백업을 쓴다 (.corrupt가 없어도).
func test_missing_main_with_good_backup_uses_the_backup() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	_save_progress(["a", "b"])
	DirAccess.remove_absolute(path)
	assert_array(Array(_load_progress())).contains_exactly(["a"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)


## 두 번째로 깨져도 처음 치운 .corrupt는 지우지 않는다.
func test_second_corruption_keeps_the_first_corrupt_copy() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	_save_progress(["a", "b"])
	_write(path, "first broken [")
	_load_progress()
	_save_progress(["a", "c"])
	_write(path, "second broken [")
	_load_progress()
	assert_str(FileAccess.get_file_as_string(SafeConfig.corrupt_path(path))).is_equal("first broken [")
	assert_str(FileAccess.get_file_as_string(SafeConfig.corrupt_path2(path))).is_equal("second broken [")


## 구매 파일은 처음부터 확인 글을 썼다: 확인 글 없는 구매 파일은 깨진 것으로 (소유를 열지 않음).
func test_purchase_file_without_checksum_is_not_trusted() -> void:
	_save_progress(["a"])
	_write(PurchaseStore.path(GameSettings.settings_path), "[store]\nowned=true\nsource=\"play\"\n")
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_false()
	assert_bool(PurchaseStore.needs_recheck).is_true()


## 구매 파일을 옮기는 도중 꺼짐: 확인된 임시 파일은 가장 새 저장이라 그대로 믿는다 (백업처럼 닫지 않음).
func test_purchase_temp_file_is_the_latest_save() -> void:
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	_save_progress(["a"])
	var store := PurchaseStore.path(GameSettings.settings_path)
	DirAccess.rename_absolute(store, SafeConfig.tmp_path(store))
	GameSettings.full_unlocked = false
	_load_progress()
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_bool(PurchaseStore.needs_recheck).is_false()


## 확인된 임시 파일이 유일본일 때 다음 저장은 먼저 그것을 백업으로 옮긴다 (저장이 실패해도 백업에서 살린다, astra 재검토 12-20).
func test_only_good_temp_is_kept_as_backup_before_the_next_save() -> void:
	var path := GameSettings.settings_path
	_save_progress(["a"])
	DirAccess.rename_absolute(path, SafeConfig.tmp_path(path))  # 본 없이 임시 파일만
	var only := FileAccess.get_file_as_string(SafeConfig.tmp_path(path))
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray(["x"]))
	assert_int(SafeConfig.save(cfg, path)).is_equal(OK)
	assert_str(FileAccess.get_file_as_string(SafeConfig.backup_path(path))).is_equal(only)
	DirAccess.remove_absolute(path)  # 이번 저장이 남지 못한 것처럼
	assert_array(Array(_load_progress())).contains_exactly(["a"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)


## astra 20.17 빌드: 20.16 옛 저장(확인 글 없음)이 잘려 설정 칸만 남으면 옛 저장으로 받지 않고 백업을 쓴다.
func test_truncated_old_save_uses_the_backup() -> void:
	var path := GameSettings.settings_path
	var whole := "[sound]\nsfx_volume=0.5\n\n[game]\ncleared_stages=PackedStringArray(\"a\", \"b\")\nhero_clears={}\nstage_records={}\n"
	_write(path, whole)
	assert_object(SafeConfig._parse(path)).is_not_null()  # 다 써진 옛 저장은 받는다
	_write(SafeConfig.backup_path(path), whole)
	_write(path, "[sound]\nsfx_volume=0.5\n")  # [game] 앞에서 잘림
	assert_object(SafeConfig._parse(path)).is_null()
	_write(path, "[sound]\nsfx_volume=0.5\n\n[game]\ncleared_stages=PackedStringArray(\"a\", \"b\")\n")  # 진행 칸 중간에서 잘림
	assert_object(SafeConfig._parse(path)).is_null()
	assert_array(Array(_load_progress())).contains_exactly(["a", "b"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)

