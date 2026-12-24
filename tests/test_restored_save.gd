extends GdUnitTestSuite
## 구글 백업에서 되살아난 저장 (12-24): 진행 기록과 설정만 오고 구매 파일은 안 온다. 다른 폰·더 새 판의 저장이어도 탈 없이 읽고,
## 모르는 것은 버리지 않는다.

const RULES := ["res://tools/build/android_res/xml/hh_backup_rules.xml", "res://tools/build/android_res/xml/hh_data_extraction_rules.xml"]
const KEEP := ["settings_path", "save_blocked", "full_unlocked", "dash_sense", "charge_start", "sfx_volume", "music_volume",
	"difficulty_id", "language", "hero_id", "hero_picked", "stage_id", "stage_picked", "cleared_stages", "hero_cleared", "hero_clears", "level_cleared",
	"stage_records", "run_records", "heroes_all_open", "title_seen", "opening_seen", "tutorial_done", "want_stage_list", "last_load"]

var _old := {}
var _store: Array


func before_test() -> void:
	for k: String in KEEP:
		_old[k] = (GameSettings as GDScript).get(k)
	_store = [PurchaseStore.source, PurchaseStore.unacked, PurchaseStore.needs_recheck]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.save_blocked = false


func after_test() -> void:
	get_tree().paused = false
	GameSettings.remove_save_files()
	for k: String in KEEP:
		(GameSettings as GDScript).set(k, _old[k])
	PurchaseStore.source = _store[0]
	PurchaseStore.unacked = _store[1]
	PurchaseStore.needs_recheck = _store[2]
	Loc.apply(GameSettings.language if GameSettings.language != "" else Loc.KO)
	GameSettings.apply_audio()


## 규칙 파일 둘이 같은 목록이고, 저장·백업·셋째 벌만 들어 있다 (구매·임시·로그·셰이더는 없음).
func test_backup_rules_hold_only_progress_files() -> void:
	var want := ["settings.cfg", "settings.cfg.bak", "settings.cfg.old"]
	assert_str(GameSettings.PATH.get_file()).is_equal(want[0])
	assert_str(SafeConfig.backup_path(want[0])).is_equal(want[1])
	assert_str(SafeConfig.old_path(want[0])).is_equal(want[2])
	assert_array(want).not_contains([PurchaseStore.path(want[0])])
	for path: String in RULES:
		var sections := {}
		var x := XMLParser.new()
		assert_int(x.open(path)).is_equal(OK)
		var at := ""
		while x.read() == OK:
			if x.get_node_type() != XMLParser.NODE_ELEMENT:
				continue
			if x.get_node_name() == "include":
				assert_str(x.get_named_attribute_value("domain")).is_equal("file")
				sections.get_or_add(at, []).append(x.get_named_attribute_value("path"))
			else:
				assert_str(x.get_node_name()).is_not_equal("exclude")  # include가 있으면 적은 것만 들어간다
				at = x.get_node_name()
		assert_array(sections.keys()).is_equal(["cloud-backup", "device-transfer"] if path.contains("extraction") else ["full-backup-content"])
		for s: Array in sections.values():
			assert_array(s).is_equal(want)


func test_export_presets_turn_backup_on() -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_int(text.count("user_data_backup/allow=true")).is_equal(2)


## 구매 파일 없이 저장만 돌아온 새 폰: 출시 판은 Play가 말하기 전까지 안 산 것으로 본다 (저장 속 옛 소유 칸도 믿지 않는다).
func test_restored_progress_does_not_open_the_full_version() -> void:
	GameSettings.full_unlocked = true
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	assert_int(GameSettings.save_settings()).is_equal(OK)
	SafeConfig.remove_all(PurchaseStore.path(GameSettings.settings_path))  # 백업에 안 들어감
	var cfg: ConfigFile = SafeConfig.read(GameSettings.settings_path)[0]
	cfg.set_value("store", "full_unlocked", true)  # 아주 옛 저장이 백업에 남았어도
	assert_bool(PurchaseStore.load_state(GameSettings.settings_path, cfg, false, true)).is_false()


## 저장에는 화면 크기·자리 같은 기기 값이 없다 (다른 폰에서 어긋날 것이 없음).
func test_saved_file_has_no_device_sized_values() -> void:
	assert_int(GameSettings.save_settings()).is_equal(OK)
	var cfg: ConfigFile = SafeConfig.read(GameSettings.settings_path)[0]
	var re := RegEx.create_from_string("(?i)screen|width|height|dpi|_px|rect|window|refresh|_hz|fps")
	for sec in cfg.get_sections():
		for key in cfg.get_section_keys(sec):
			assert_object(re.search(key)).override_failure_message("기기 값으로 보이는 칸: %s/%s" % [sec, key]).is_null()
			assert_bool(cfg.get_value(sec, key) is Vector2 or cfg.get_value(sec, key) is Rect2).is_false()


## 더 새 판의 저장 (모르는 영웅·전장·난이도·언어·단계·칸): 판이 열리고, 아는 기록은 읽히고, 모르는 것은 저장해도 그대로 남는다.
func test_save_from_a_newer_build_opens_and_keeps_what_we_do_not_know() -> void:
	assert_int(GameSettings.save_settings()).is_equal(OK)
	var cfg: ConfigFile = SafeConfig.read(GameSettings.settings_path)[0]
	cfg.set_value("meta", "save_version", SaveMigration.CURRENT + 3)
	cfg.set_value("controls", "dash_sense", 9)
	cfg.set_value("sound", "sfx_volume", 7.5)
	cfg.set_value("game", "difficulty_id", "nightmare")
	cfg.set_value("game", "hero_id", "new_hero")
	cfg.set_value("game", "stage_id", "new_stage_1700")
	cfg.set_value("display", "language", "ja")
	cfg.set_value("game", "cleared_stages", PackedStringArray(["hansan_1592", "new_stage_1700"]))
	cfg.set_value("game", "hero_cleared", {"yi_sun_sin": PackedStringArray(["hansan_1592"]), "new_hero": PackedStringArray(["new_stage_1700"])})
	cfg.set_value("game", "level_cleared", {"yi_sun_sin/0": PackedStringArray(["hansan_1592"]), "new_hero/4": PackedStringArray(["new_stage_1700"])})
	cfg.set_value("future", "thing", 42)
	assert_int(SafeConfig.save(cfg, GameSettings.settings_path)).is_equal(OK)
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.tutorial_done = true
	GameSettings.want_stage_list = false
	GameSettings.stage_picked = false
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().process_frame
	assert_object(main.player.hero).is_not_null()
	assert_object(main.run_config.stage).is_not_null()
	assert_float(GameSettings.sfx_volume).is_equal(1.0)  # 넘는 값은 끝값으로
	assert_str(InputSensitivity.label(GameSettings.dash_sense)).is_not_empty()
	assert_bool(DifficultyUnlock.cleared_at(&"yi_sun_sin", 0).has("hansan_1592")).is_true()
	assert_int(GameSettings.save_settings()).is_equal(OK)
	main.free()
	var back: ConfigFile = SafeConfig.read(GameSettings.settings_path)[0]
	assert_int(int(back.get_value("meta", "save_version"))).is_equal(SaveMigration.CURRENT + 3)
	assert_int(int(back.get_value("future", "thing"))).is_equal(42)
	assert_array(Array(back.get_value("game", "hero_cleared")["new_hero"])).is_equal(["new_stage_1700"])
	assert_array(Array(back.get_value("game", "level_cleared")["new_hero/4"])).is_equal(["new_stage_1700"])
