extends GdUnitTestSuite
## 저장 파일 버전 칸 (SaveMigration): 옛 저장(버전 칸 없음)을 읽고, 쓰면 버전이 붙고, 전장 이름 바꾸기, 더 새 저장은 그대로.

## load_settings가 덮어쓰는 정적 값들 (시험 뒤 되돌려 다른 시험에 새지 않게).
const STATE_FIELDS := [
	"sfx_volume", "music_volume", "haptics_enabled", "vocals_enabled",
	"story_enabled", "difficulty_id", "show_stats", "enemy_hp_bars", "combo_text", "tutorial_enabled",
	"tutorial_seen_heroes", "coach_seen", "tips_seen", "tips_enabled", "hero_id", "stage_id", "intro_seen",
	"seen_stories", "cleared_stages", "hero_clears", "hero_cleared", "level_cleared", "stage_records",
]

## 정적 값을 이름으로 읽고 쓰려면 클래스를 스크립트 객체로 다룬다.
func _gs() -> GDScript:
	return GameSettings


var path: String
var _old_path: String
var _old_state: Dictionary = {}


func before_test() -> void:
	_old_path = GameSettings.settings_path
	_old_state.clear()
	for f in STATE_FIELDS:
		var v: Variant = _gs().get(f)
		_old_state[f] = v.duplicate() if (v is Dictionary or v is Array) else v
	path = "user://test_save_mig_%d.cfg" % OS.get_process_id()
	GameSettings.settings_path = path
	DirAccess.remove_absolute(path)


func after_test() -> void:
	DirAccess.remove_absolute(path)
	GameSettings.settings_path = _old_path
	for f in STATE_FIELDS:
		_gs().set(f, _old_state[f])
	GameSettings.apply_audio()


## 0.4.x 모양의 옛 저장 (버전 칸 없음).
func _write_old_save(extra: Dictionary = {}) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray(["hansan_1592", "manchuria_395"]))
	cfg.set_value("game", "hero_cleared", {"yi_sun_sin": PackedStringArray(["hansan_1592"])})
	cfg.set_value("game", "level_cleared", {"yi_sun_sin/1": PackedStringArray(["hansan_1592"])})
	cfg.set_value("game", "stage_records", {"yi_sun_sin/hansan_1592": {"level": 7, "time": 88.5}})
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "difficulty_id", "hard")
	cfg.set_value("sound", "sfx_volume", 0.3)
	for k in extra:
		cfg.set_value(extra[k][0], k, extra[k][1])
	assert_int(cfg.save(path)).is_equal(OK)


func _saved_version() -> int:
	var cfg := ConfigFile.new()
	assert_int(cfg.load(path)).is_equal(OK)
	return SaveMigration.version_of(cfg)


func test_missing_version_reads_as_zero() -> void:
	assert_int(SaveMigration.version_of(ConfigFile.new())).is_equal(0)
	var bad := ConfigFile.new()
	bad.set_value("meta", "save_version", -3)
	assert_int(SaveMigration.version_of(bad)).is_equal(0)


## 없앤 큰 기술 단추가 켜진 채 남은 옛 저장: 오류 없이 읽고 나머지 값은 그대로, 다시 써도 읽힌다.
func test_old_save_with_the_removed_skill_button_still_loads() -> void:
	_write_old_save({"skill_button_enabled": ["controls", true], "combo_text": ["display", false]})
	GameSettings.load_settings()
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	assert_float(GameSettings.sfx_volume).is_equal_approx(0.3, 0.001)
	assert_bool(GameSettings.combo_text).is_false()
	assert_int(GameSettings.save_settings()).is_equal(OK)
	GameSettings.load_settings()
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")


func test_old_save_loads_with_every_value() -> void:
	_write_old_save()
	GameSettings.load_settings()
	assert_array(Array(GameSettings.cleared_stages)).is_equal(["hansan_1592", "manchuria_395"])
	assert_array(Array(GameSettings.hero_cleared["yi_sun_sin"])).is_equal(["hansan_1592"])
	assert_float(float(GameSettings.stage_records["yi_sun_sin/hansan_1592"]["time"])).is_equal(88.5)
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	assert_float(GameSettings.sfx_volume).is_equal_approx(0.3, 0.001)


func test_saving_an_old_file_stamps_the_current_version_and_keeps_the_rest() -> void:
	_write_old_save()
	assert_int(_saved_version()).is_equal(0)
	GameSettings.load_settings()
	assert_int(GameSettings.save_settings()).is_equal(OK)
	assert_int(_saved_version()).is_equal(SaveMigration.CURRENT)
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.load_settings()
	assert_array(Array(GameSettings.cleared_stages)).is_equal(["hansan_1592", "manchuria_395"])


func test_fresh_save_gets_the_version() -> void:
	assert_int(GameSettings.save_settings()).is_equal(OK)
	assert_int(_saved_version()).is_equal(SaveMigration.CURRENT)


func test_migrate_twice_is_the_same() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray(["a"]))
	SaveMigration.migrate(cfg)
	SaveMigration.migrate(cfg)
	assert_int(SaveMigration.version_of(cfg)).is_equal(SaveMigration.CURRENT)
	assert_array(Array(cfg.get_value("game", "cleared_stages"))).is_equal(["a"])


func test_newer_save_is_left_alone() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "save_version", 99)
	cfg.set_value("game", "cleared_stages", PackedStringArray(["z"]))
	assert_int(SaveMigration.migrate(cfg)).is_equal(99)
	assert_int(SaveMigration.version_of(cfg)).is_equal(99)
	_write_old_save({"save_version": ["meta", 99]})
	GameSettings.load_settings()
	assert_int(GameSettings.save_settings()).is_equal(OK)
	assert_int(_saved_version()).is_equal(99)  # 옛 판이 새 저장을 덮어 쓰며 버전을 낮추지 않는다


func test_rename_stages_changes_every_place_and_merges() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "stage_id", "old_a")
	cfg.set_value("game", "cleared_stages", PackedStringArray(["old_a", "keep", "new_a"]))
	cfg.set_value("game", "hero_cleared", {"h": PackedStringArray(["old_a", "keep"])})
	cfg.set_value("game", "level_cleared", {"h/2": PackedStringArray(["old_a"])})
	cfg.set_value("game", "stage_records", {
		"h/old_a": {"level": 9, "time": 0.0},
		"h/new_a": {"level": 4, "time": 70.0},
		"h/keep": {"level": 1, "time": 5.0},
	})
	SaveMigration.rename_stages(cfg, {"old_a": "new_a"})
	SaveMigration.rename_stages(cfg, {"old_a": "new_a"})  # 두 번 돌려도 같다
	assert_str(str(cfg.get_value("game", "stage_id"))).is_equal("new_a")
	assert_array(Array(cfg.get_value("game", "cleared_stages"))).is_equal(["new_a", "keep"])
	assert_array(Array(cfg.get_value("game", "hero_cleared")["h"])).is_equal(["new_a", "keep"])
	assert_array(Array(cfg.get_value("game", "level_cleared")["h/2"])).is_equal(["new_a"])
	var rec: Dictionary = cfg.get_value("game", "stage_records")
	assert_bool(rec.has("h/old_a")).is_false()
	assert_int(int(rec["h/new_a"]["level"])).is_equal(9)  # 더 높은 경지
	assert_float(float(rec["h/new_a"]["time"])).is_equal(70.0)  # 0은 '못 이김'이라 70초가 남는다
	assert_float(float(rec["h/keep"]["time"])).is_equal(5.0)


func test_empty_rename_table_changes_nothing() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray(["a"]))
	SaveMigration.rename_stages(cfg, {})
	assert_array(Array(cfg.get_value("game", "cleared_stages"))).is_equal(["a"])


func test_rename_only_touches_keys_the_file_has() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray(["old_a"]))
	SaveMigration.rename_stages(cfg, {"old_a": "new_a"})
	assert_array(Array(cfg.get_value("game", "cleared_stages"))).is_equal(["new_a"])
	for key in ["stage_id", "hero_cleared", "level_cleared", "stage_records"]:
		assert_bool(cfg.has_section_key("game", key)).is_false()


func test_broken_version_value_counts_as_zero() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "save_version", [1, 2])
	assert_int(SaveMigration.version_of(cfg)).is_equal(0)
	cfg.set_value("meta", "save_version", "x")
	assert_int(SaveMigration.version_of(cfg)).is_equal(0)


func test_saving_records_which_build_wrote_the_file() -> void:
	assert_int(GameSettings.save_settings()).is_equal(OK)
	var cfg := ConfigFile.new()
	assert_int(cfg.load(path)).is_equal(OK)
	assert_int(int(cfg.get_value("meta", "written_by", -1))).is_equal(SaveMigration.CURRENT)


func test_newer_save_written_by_an_older_build_is_caught_up_later() -> void:
	# 새 판(버전 99)이 쓴 저장을 옛 판이 열어 저장하면 written_by는 옛 판 값이 된다 → 새 판이 다시 읽을 때 옛 판 버전부터 옮긴다
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "save_version", SaveMigration.CURRENT + 1)
	cfg.set_value("meta", "written_by", SaveMigration.CURRENT)
	assert_int(SaveMigration.migrate(cfg)).is_equal(SaveMigration.CURRENT + 1)  # 이 판은 새 저장이라 손대지 않는다
	# 새 판의 눈: save_version 2, written_by 1 → 1부터 다시 (여기서는 CURRENT=1이므로 시작 버전만 확인)
	var v := mini(SaveMigration.version_of(cfg), int(cfg.get_value("meta", "written_by")))
	assert_int(v).is_equal(SaveMigration.CURRENT)
