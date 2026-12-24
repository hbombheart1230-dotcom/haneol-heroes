extends GdUnitTestSuite
## 저장의 남은 의심 둘 (안드로이드 출시 점검 12-24):
## ① 진행 파일을 한 번 못 읽은 실행에서 그사이 이긴 기록이, 다시 읽히는 순간 파일 값에 덮이지 않는다 (둘을 합친다).
## ② 전원이 갑자기 끊겨 방금 쓴 것(본 파일·백업)이 함께 비어도, 한참 전에 쓴 셋째 벌에서 살린다.

const KEEP := [&"settings_path", &"full_unlocked", &"cleared_stages", &"hero_cleared", &"hero_clears", &"level_cleared",
	&"stage_records", &"run_records", &"save_blocked", &"heroes_all_open", &"hero_id", &"hero_picked", &"sfx_volume",
	&"language", &"last_load", &"stage_id", &"stage_picked", &"tutorial_seen_heroes"]
const HERO := "yi_sun_sin"

var _old := {}
var _recording := true


func before_test() -> void:
	_recording = RunRecords.recording
	RunRecords.recording = true  # 앞의 시뮬 시험이 꺼 두었을 수 있다 (순서 의존)
	for k: StringName in KEEP:
		_old[k] = (GameSettings as Script).get(k)
	GameSettings.settings_path = GameSettings.test_path()
	_unblock(GameSettings.settings_path)
	GameSettings.remove_save_files()
	GameSettings.save_blocked = false
	_fresh_memory()


func after_test() -> void:
	RunRecords.recording = _recording
	_unblock(GameSettings.settings_path)
	GameSettings.remove_save_files()
	for k: StringName in KEEP:
		(GameSettings as Script).set(k, _old[k])
	GameSettings.apply_audio()


## 앱을 막 켠 것처럼 비운다.
func _fresh_memory() -> void:
	GameSettings.full_unlocked = false
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.hero_cleared = {}
	GameSettings.hero_clears = {}
	GameSettings.level_cleared = {}
	GameSettings.stage_records = {}
	GameSettings.run_records = {}
	GameSettings.hero_picked = false
	GameSettings.stage_picked = false
	GameSettings.sfx_volume = 0.8


func _win(stage: StringName, level: int, seconds: float) -> void:
	RunEnd.apply(load("res://data/heroes/yi_sun_sin.tres"), stage, 5, true, seconds, level)
	RunRecords.submit(HERO, stage, level, seconds, 0, 3)


## 그 자리를 폴더로 막아 '못 읽음'을 만든다 (본 파일은 옆에 둔다).
func _block(path: String) -> void:
	DirAccess.rename_absolute(path, path + ".aside")
	DirAccess.make_dir_absolute(path)


func _unblock(path: String) -> void:
	if DirAccess.dir_exists_absolute(path):
		DirAccess.remove_absolute(path)
		DirAccess.rename_absolute(path + ".aside", path)


## 두 전장을 이긴 저장을 만들고, 앱을 새로 켰는데 한 번 못 읽은 실행으로 만든다.
func _saved_then_unreadable() -> void:
	_win(&"hansan_1592", 0, 200.0)
	_win(&"myeongnyang_1597", 0, 240.0)
	GameSettings.sfx_volume = 0.3
	assert_int(GameSettings.save_settings()).is_equal(OK)
	_block(GameSettings.settings_path)
	_fresh_memory()
	GameSettings.load_settings()
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.IO_ERROR)


func test_wins_of_an_unreadable_session_survive_when_the_file_reads_again() -> void:
	_saved_then_unreadable()
	_win(&"noryang_1598", 0, 300.0)
	_win(&"hansan_1592", 0, 150.0)  # 이미 이긴 전장을 더 빨리
	assert_int(GameSettings.save_settings()).is_not_equal(OK)  # 못 읽은 파일은 덮지 않는다
	_unblock(GameSettings.settings_path)
	GameSettings.load_settings()  # 다음 장면
	_fresh_memory()
	GameSettings.load_settings()  # 앱을 다시 켬: 파일에 남아 있어야 한다
	assert_array(Array(GameSettings.hero_cleared[HERO])).contains_exactly_in_any_order(
		["hansan_1592", "myeongnyang_1597", "noryang_1598"])
	assert_array(Array(GameSettings.cleared_stages)).contains_exactly_in_any_order(["hansan_1592", "myeongnyang_1597", "noryang_1598"])
	assert_int(int(GameSettings.hero_clears[HERO])).is_equal(3)  # 이미 센 전장은 두 번 세지 않는다
	assert_array(Array(GameSettings.level_cleared["yi_sun_sin/0"])).contains(["noryang_1598"])
	assert_float(float(GameSettings.record_of(HERO, &"hansan_1592")["time"])).is_equal_approx(150.0, 0.01)
	assert_float(float(GameSettings.record_of(HERO, &"myeongnyang_1597")["time"])).is_equal_approx(240.0, 0.01)
	assert_float(float(RunRecords.best(HERO, &"noryang_1598", 0)["t"])).is_equal_approx(300.0, 0.01)
	assert_int(RunRecords.board(&"hansan_1592", 0).size()).is_equal(2)
	assert_float(float(RunRecords.board(&"hansan_1592", 0)[0]["t"])).is_equal_approx(150.0, 0.01)
	assert_float(GameSettings.sfx_volume).is_equal_approx(0.3, 0.001)  # 설정은 파일 것


## 앱을 켠 채 잠깐 못 읽었다가 읽힘: 메모리와 파일이 같은 기록이라 두 배가 되지 않는다.
func test_same_records_are_not_doubled() -> void:
	_win(&"hansan_1592", 0, 200.0)
	assert_int(GameSettings.save_settings()).is_equal(OK)
	_block(GameSettings.settings_path)
	GameSettings.load_settings()
	_unblock(GameSettings.settings_path)
	GameSettings.load_settings()
	assert_int(RunRecords.board(&"hansan_1592", 0).size()).is_equal(1)
	assert_int(int(GameSettings.hero_clears[HERO])).is_equal(1)
	assert_array(Array(GameSettings.hero_cleared[HERO])).contains_exactly(["hansan_1592"])


## 그 파일이 마지막으로 쓰인 때를 뒤로 돌린다 (리눅스 touch). 못 하면 거짓.
func _age(path: String, minutes: int) -> bool:
	return OS.execute("touch", ["-d", "%d minutes ago" % minutes, ProjectSettings.globalize_path(path)]) == 0


func _save_stages(stages: Array) -> void:
	GameSettings.cleared_stages = PackedStringArray(stages)
	assert_int(GameSettings.save_settings()).is_equal(OK)


func test_power_cut_that_empties_main_and_backup_keeps_an_older_copy() -> void:
	if OS.get_name() == "Windows":
		return  # touch가 없다 (Actions 리눅스에서 본다)
	var path := GameSettings.settings_path
	_save_stages(["a", "b"])
	assert_bool(_age(path, 30)).is_true()  # 지난 판은 30분 전: 디스크에 다 내려갔다
	_save_stages(["a", "b", "c"])  # 판 끝
	_save_stages(["a", "b", "c"])  # 곧바로 설정 하나 더
	for p: String in [path, SafeConfig.backup_path(path)]:  # 둘 다 방금 쓴 파일: 전원이 끊기면 이름만 남고 속이 빈다
		FileAccess.open(p, FileAccess.WRITE).close()
	_fresh_memory()
	GameSettings.load_settings()
	assert_array(Array(GameSettings.cleared_stages)).contains_exactly(["a", "b"])
	assert_int(GameSettings.last_load).is_equal(SafeConfig.Loaded.FROM_BACKUP)
