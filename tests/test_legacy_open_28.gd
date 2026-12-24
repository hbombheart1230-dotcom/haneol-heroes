extends GdUnitTestSuite
## 옛 저장의 '전장 통째' 열림 (사용자 12-24, S20: 한산 보통만 이긴 옛 저장에서 명량 어려움이 열림):
## 옛 저장 세 꼴에서 읽은 뒤 열림표가 같은 이긴 기록의 새 저장과 같고, 두 번 읽어도 같고, 이긴 기록·으뜸 다섯·구매·설정은 그대로.
## 저장이 실패하면 파일은 원본 그대로. 원정과 네 영웅도 같은 길.

const HEROES: Array[StringName] = [&"yi_sun_sin", &"gwanggaeto", &"shin_saimdang", &"sejong"]
const YI := &"yi_sun_sin"
const HANSAN := &"hansan_1592"
const MYEONG := &"myeongnyang_1597"
const NORYANG := &"noryang_1598"
const ONLY_HANSAN := [[YI, HANSAN, 0]]
const THREE_NORMAL := [[YI, HANSAN, 0], [YI, MYEONG, 0], [YI, NORYANG, 0]]
const THROUGH_HARD := [[YI, HANSAN, 0], [YI, MYEONG, 0], [YI, NORYANG, 0], [YI, HANSAN, 1]]
## load_settings가 덮는 값들 (시험 뒤 되돌린다).
const FIELDS := ["skill_button_enabled", "dash_sense", "charge_start", "sfx_volume", "music_volume", "haptics_enabled",
	"vocals_enabled", "story_enabled", "difficulty_id", "show_stats", "enemy_hp_bars", "combo_text", "test_toggles", "test_open_all",
	"tutorial_enabled", "tutorial_seen_heroes", "coach_seen", "tips_seen", "tips_enabled", "hero_id", "stage_id", "intro_seen",
	"opening_seen", "seen_stories", "cleared_stages", "hero_clears", "lesson_heroes", "lesson_skip_wins", "hero_cleared",
	"level_cleared", "stage_records", "run_records", "heroes_all_open", "hero_unlock_seen", "hero_unlock_pending", "language",
	"full_unlocked", "fake_store", "settings_path", "save_blocked", "last_load"]

var _old := {}
var _old_store: Array
var _heroes := {}  # 붙잡아 둔다: 놓으면 물을 때마다 영웅 자료를 새로 읽어 한 시험이 3분 걸렸다


func before_test() -> void:
	for f: String in FIELDS:
		var v: Variant = (GameSettings as GDScript).get(f)
		_old[f] = v.duplicate(true) if v is Dictionary else v
	_old_store = [PurchaseStore.source, PurchaseStore.unacked, PurchaseStore.needs_recheck]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.test_open_all = false
	FullUnlock.rules_override = null
	PurchaseLockTest.clear()
	_forget()


func after_test() -> void:
	_unblock(SafeConfig.tmp_path(GameSettings.settings_path))
	GameSettings.remove_save_files()
	for f: String in FIELDS:
		(GameSettings as GDScript).set(f, _old[f])
	PurchaseStore.source = _old_store[0]
	PurchaseStore.unacked = _old_store[1]
	PurchaseStore.needs_recheck = _old_store[2]
	GameSettings.apply_audio()
	Loc.apply(GameSettings.language if GameSettings.language != "" else Loc.KO)


## 앱을 새로 켠 것처럼 진행 메모리를 비운다.
func _forget() -> void:
	GameSettings.cleared_stages = PackedStringArray()
	for f in ["level_cleared", "hero_cleared", "hero_clears", "stage_records", "run_records"]:
		(GameSettings as GDScript).set(f, {})


func _hero(id: StringName) -> HeroData:
	if not _heroes.has(id):
		_heroes[id] = load("res://data/heroes/%s.tres" % id)
	return _heroes[id]


## 네 영웅 × 네 전장 주인 × 단계 × 칸의 열림표.
func _table() -> Dictionary:
	var out := {}
	for h in HEROES:
		for o in HEROES:
			for e in DifficultyList.get_default().entries:
				for sid in _hero(o).campaign.ids():
					out["%s/%s/%s/%s" % [h, o, e.id, sid]] = DifficultyUnlock.is_open(e, _hero(h), _hero(o), null, null, sid)
	return out


func _win(wins: Array) -> void:
	for w: Array in wins:
		RunEnd.apply(_hero(w[0]), w[1], 5, true, 100.0 + float(w[2]), w[2])
		RunRecords.submit(w[0], w[1], w[2], 100.0 + float(w[2]), 0, 3)


## 새로 깐 앱에서 이겨 저장하고 다시 켠 열림표.
func _new_table(wins: Array) -> Dictionary:
	GameSettings.remove_save_files()
	_forget()
	GameSettings.load_settings()
	_win(wins)
	assert_int(GameSettings.save_settings()).is_equal(OK)
	_forget()
	GameSettings.load_settings()
	var t := _table()
	GameSettings.remove_save_files()
	_forget()
	return t


## 같은 이긴 기록의 옛 저장 파일 (확인 글·버전 칸 없음). mark: 연 기록 칸에 든 옛 자국 ({} = 칸 자체가 없음).
func _write_old(wins: Array, mark: Dictionary) -> void:
	_forget()
	_win(wins)
	var lc := GameSettings.level_cleared.duplicate(true)
	lc.erase("~opened")
	lc.merge(mark)
	var c := ConfigFile.new()
	for f in ["cleared_stages", "hero_clears", "hero_cleared", "stage_records"]:
		c.set_value("game", f, (GameSettings as GDScript).get(f))
	c.set_value("game", "level_cleared", lc)
	c.set_value("game", "hero_id", "yi_sun_sin")
	c.set_value("records", "run_records", GameSettings.run_records)
	c.set_value("sound", "sfx_volume", 0.35)
	assert_int(c.save(GameSettings.settings_path)).is_equal(OK)
	_forget()


## S20에 남은 모양: 12-04~12-24 판이 옛 저장을 읽고 적은 자국.
func _s20_mark(wins: Array) -> Dictionary:
	var snap := PackedStringArray()
	for w: Array in wins:
		snap.append("%s/%d/%s" % [w[0], w[2], w[1]])
	return {"~legacy": snap, "~opened": PackedStringArray(["yi_sun_sin|yi_sun_sin|hard", "yi_sun_sin|yi_sun_sin|hell",
		"yi_sun_sin|yi_sun_sin|hard|hansan_1592"])}


func _records() -> Dictionary:
	var levels := {}
	for k: String in GameSettings.level_cleared:
		if not k.begins_with("~"):
			levels[k] = GameSettings.level_cleared[k]
	return {"levels": levels, "hero": GameSettings.hero_cleared, "clears": GameSettings.hero_clears,
		"stages": GameSettings.cleared_stages, "best": GameSettings.stage_records, "runs": GameSettings.run_records}


## 옛 저장 한 꼴: 읽기 → 다시 읽기 → 저장하고 읽기, 매번 새 저장과 같은 열림표와 같은 기록.
func _check(wins: Array) -> void:
	var want := _new_table(wins)
	for mark: Dictionary in [{}, _s20_mark(wins)]:
		GameSettings.remove_save_files()
		_forget()
		_win(wins)
		var records := var_to_str(_records())
		_write_old(wins, mark)
		for i in 3:
			if i == 2:
				assert_int(GameSettings.save_settings()).is_equal(OK)
			_forget()
			GameSettings.load_settings()
			assert_dict(_table()).is_equal(want)
			assert_str(var_to_str(_records())).is_equal(records)
			assert_float(GameSettings.sfx_volume).is_equal_approx(0.35, 0.001)


func test_only_hansan_normal() -> void:
	_check(ONLY_HANSAN)
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hard/hansan_1592"]).is_true()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hard/myeongnyang_1597"]).is_false()


func test_three_normal() -> void:
	_check(THREE_NORMAL)
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hard/noryang_1598"]).is_true()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hell/hansan_1592"]).is_false()


func test_won_through_hard() -> void:
	_check(THROUGH_HARD)
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hell/hansan_1592"]).is_true()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hell/myeongnyang_1597"]).is_false()


## 원정과 다른 영웅도 같은 길: 순신이 세종 1장, 세종·광개토·사임당이 제 1장을 이긴 옛 저장.
func test_expedition_and_all_heroes() -> void:
	var wins := [[YI, _hero(&"sejong").campaign.ids()[0], 0]]
	for h in HEROES:
		wins.append([h, _hero(h).campaign.ids()[0], 0])
	_check(wins)


## 통째 열림으로 어려움·지옥을 정말 이긴 칸은 앞 단계를 안 이겼어도 다시 할 수 있다.
func test_level_really_won_stays_open() -> void:
	_write_old([[YI, HANSAN, 0], [YI, MYEONG, 2]], _s20_mark(ONLY_HANSAN))
	GameSettings.load_settings()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hell/myeongnyang_1597"]).is_true()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hell/noryang_1598"]).is_false()


## 산 것은 그대로 (구매 파일은 따로).
func test_purchase_stays() -> void:
	_write_old(ONLY_HANSAN, _s20_mark(ONLY_HANSAN))
	PurchaseStore.source = PurchaseStore.SOURCE_PLAY
	assert_int(PurchaseStore.save(GameSettings.settings_path, true)).is_equal(OK)
	for i in 2:
		GameSettings.full_unlocked = false
		GameSettings.load_settings()
		assert_bool(GameSettings.full_unlocked).is_true()
		assert_str(PurchaseStore.source).is_equal(PurchaseStore.SOURCE_PLAY)
		assert_int(GameSettings.save_settings()).is_equal(OK)


## 저장이 실패하면 원본 파일은 한 글자도 안 바뀌고, 다음에 다시 읽으면 똑같이 정리된다.
func test_failed_save_keeps_the_original_file() -> void:
	_write_old(ONLY_HANSAN, _s20_mark(ONLY_HANSAN))
	var before := FileAccess.get_file_as_bytes(GameSettings.settings_path)
	var tmp := SafeConfig.tmp_path(GameSettings.settings_path)
	DirAccess.make_dir_absolute(tmp)  # 쓰기 실패 흉내
	FileAccess.open(tmp + "/x", FileAccess.WRITE).close()
	GameSettings.load_settings()
	assert_int(GameSettings.save_settings()).is_not_equal(OK)
	assert_array(FileAccess.get_file_as_bytes(GameSettings.settings_path)).is_equal(before)
	_unblock(tmp)
	GameSettings.save_failed_path = ""
	_forget()
	GameSettings.load_settings()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hard/hansan_1592"]).is_true()
	assert_bool(_table()["yi_sun_sin/yi_sun_sin/hard/myeongnyang_1597"]).is_false()


func _unblock(path: String) -> void:
	if DirAccess.dir_exists_absolute(path):
		DirAccess.remove_absolute(path + "/x")
		DirAccess.remove_absolute(path)
