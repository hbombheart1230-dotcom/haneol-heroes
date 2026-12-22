extends GdUnitTestSuite
## 코드 훑기 12-22 (결제·기록): ① 구매 파일을 잠깐 못 읽었으면 '모름' — owned=false를 쓰지 않는다 (진짜 환불은 잠금)
## ② 본 파일이 깨지면 확인된 임시 파일 → 백업 순서 ③ 저장 실패가 남아 있으면 다시 읽기가 메모리를 덮지 않는다
## · 옛 저장(확인 글 전)을 그대로 읽는다.

var _old: Array


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.full_unlocked, GameSettings.cleared_stages,
		PurchaseStore.source, PurchaseStore.unacked, PurchaseStore.needs_recheck]
	GameSettings.settings_path = GameSettings.test_path()
	_clean()
	GameSettings.full_unlocked = false
	GameSettings.cleared_stages = PackedStringArray()
	PurchaseStore.source = ""
	PurchaseStore.unacked = PackedStringArray()
	PurchaseStore.needs_recheck = false


func after_test() -> void:
	_clean()
	GameSettings.settings_path = _old[0]
	GameSettings.full_unlocked = _old[1]
	GameSettings.cleared_stages = _old[2]
	PurchaseStore.source = _old[3]
	PurchaseStore.unacked = _old[4]
	PurchaseStore.needs_recheck = _old[5]


func _clean() -> void:
	var p := GameSettings.settings_path
	for d: String in [SafeConfig.tmp_path(p), PurchaseStore.path(p)]:
		if DirAccess.dir_exists_absolute(d):
			DirAccess.remove_absolute(d)
	GameSettings.remove_save_files()
	GameSettings.save_blocked = false


func _store_owned() -> bool:
	var c := ConfigFile.new()
	assert_int(c.load(PurchaseStore.path(GameSettings.settings_path))).is_equal(OK)
	return bool(c.get_value("store", "owned", false))


## 산 사람의 구매 파일을 만든 뒤 '못 읽음'(그 자리가 폴더)으로 읽고, 파일을 되돌려 놓는다.
func _buy_then_fail_to_read() -> void:
	var sp := PurchaseStore.path(GameSettings.settings_path)
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	GameSettings.full_unlocked = true
	assert_int(GameSettings.save_settings()).is_equal(OK)
	var aside := sp + ".aside"
	assert_int(DirAccess.rename_absolute(sp, aside)).is_equal(OK)
	DirAccess.make_dir_absolute(sp)
	GameSettings.full_unlocked = false  # 앱을 새로 켠 것처럼: 메모리는 처음 값
	PurchaseStore.source = ""
	GameSettings.load_settings()
	DirAccess.remove_absolute(sp)
	assert_int(DirAccess.rename_absolute(aside, sp)).is_equal(OK)


func test_unreadable_purchase_file_is_never_overwritten_with_not_owned() -> void:
	_buy_then_fail_to_read()
	GameSettings.cleared_stages = PackedStringArray(["a"])
	GameSettings.save_settings()  # 판 기록 저장: 구매는 모름이라 쓰지 않는다
	assert_bool(_store_owned()).is_true()
	GameSettings.full_unlocked = false
	GameSettings.load_settings()  # 읽히면 산 것이 돌아온다
	assert_bool(GameSettings.full_unlocked).is_true()


func test_store_refund_answer_after_unreadable_still_locks() -> void:
	_buy_then_fail_to_read()
	var service: PurchaseService = auto_free(PurchaseService.new())
	service.backend = FakePurchaseBackend.new()
	service._on_ownership(false)  # 스토어가 '안 가짐'이라고 알려 줌 = 진짜 환불
	assert_bool(_store_owned()).is_false()


func test_broken_main_uses_checked_temp_before_old_backup() -> void:
	var path := GameSettings.settings_path
	var older := ConfigFile.new()
	older.set_value("game", "n", 1)
	assert_int(SafeConfig.save(older, path)).is_equal(OK)
	var newer := ConfigFile.new()
	newer.set_value("game", "n", 2)
	assert_int(SafeConfig.save(newer, path)).is_equal(OK)  # 백업 = 1
	DirAccess.rename_absolute(path, SafeConfig.tmp_path(path))  # 가장 새 것은 임시 파일에
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("[game\nn=")  # 본 파일 위 복사 도중 꺼짐
	f.close()
	var got := SafeConfig.read(path)
	assert_int((got[0] as ConfigFile).get_value("game", "n", 0)).is_equal(2)
	assert_int(got[1]).is_equal(SafeConfig.Loaded.FROM_TMP)


func test_all_three_broken_is_still_corrupt() -> void:
	var path := GameSettings.settings_path
	for p: String in [path, SafeConfig.tmp_path(path), SafeConfig.backup_path(path)]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("[game\nn=")
		f.close()
	assert_int(SafeConfig.read(path)[1]).is_equal(SafeConfig.Loaded.CORRUPT)


func test_reload_after_failed_save_keeps_memory() -> void:
	var path := GameSettings.settings_path
	GameSettings.cleared_stages = PackedStringArray(["a"])
	assert_int(GameSettings.save_settings()).is_equal(OK)
	DirAccess.make_dir_absolute(SafeConfig.tmp_path(path))  # 쓰기 실패 (공간 부족 흉내)
	GameSettings.cleared_stages = PackedStringArray(["a", "b"])
	assert_int(GameSettings.save_settings()).is_not_equal(OK)
	GameSettings.load_settings()  # 판을 다시 열며 다시 읽음
	assert_array(Array(GameSettings.cleared_stages)).contains_exactly(["a", "b"])
	DirAccess.remove_absolute(SafeConfig.tmp_path(path))
	GameSettings.load_settings()  # 쓸 수 있게 되면 먼저 쓰고 읽는다
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.load_settings()
	assert_array(Array(GameSettings.cleared_stages)).contains_exactly(["a", "b"])


func test_old_save_without_checksum_still_loads() -> void:
	var c := ConfigFile.new()  # 20.16까지의 저장 모양 (확인 글 없음)
	c.set_value("game", "cleared_stages", PackedStringArray(["hansan_1592"]))
	c.set_value("game", "hero_clears", {})
	c.set_value("game", "stage_records", {})
	assert_int(c.save(GameSettings.settings_path)).is_equal(OK)
	GameSettings.load_settings()
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.OK)
	assert_array(Array(GameSettings.cleared_stages)).contains_exactly(["hansan_1592"])
