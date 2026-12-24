extends GdUnitTestSuite
## 깬 시간 기록 (사용자 12-08): 오락실 으뜸 다섯(전장 × 난이도, 빠른 순, 이니셜 3자) + 개인 기록(가장 빠름·첫 도전에 이김·한 대도 안 맞음).
## 폰 안 저장만, 판본이 바뀌어도 남고(옛 저장 = 빈 기록), 시뮬·봇은 기록 안 함. 결과 화면 이니셜 새기기·전장 고르기 두루마리.

const HANGUL := "[가-힣]"

var _old := []


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.run_records, RunRecords.recording, Loc.english, GameSettings.hero_cleared,
		GameSettings.level_cleared, GameSettings.difficulty_id]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.run_records = {}
	RunRecords.recording = true


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old[0]
	GameSettings.run_records = _old[1]
	RunRecords.recording = _old[2]
	Loc.apply(Loc.EN if _old[3] else Loc.KO)
	GameSettings.hero_cleared = _old[4]
	GameSettings.level_cleared = _old[5]
	GameSettings.difficulty_id = _old[6]


func _times(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> float: return float(e["t"]))


## 순수 로직: 빠른 순, 다섯까지, 같은 시간은 먼저 세운 기록이 앞.
func test_board_order_and_cap() -> void:
	var list: Array = []
	for t in [300.0, 200.0, 250.0, 200.0, 400.0, 100.0]:
		var at := RunRecords.rank_in(list, t)
		if at >= 0:
			list = RunRecords.inserted(list, {"t": t}, at)
	assert_array(_times(list)).is_equal([100.0, 200.0, 200.0, 250.0, 300.0])
	assert_int(RunRecords.rank_in(list, 500.0)).is_equal(-1)  # 다섯 밖
	assert_int(RunRecords.rank_in(list, 300.0)).is_equal(-1)  # 다섯째와 같으면 먼저 세운 쪽
	assert_int(RunRecords.rank_in(list, 299.0)).is_equal(4)


## 이긴 판: 다섯 안이면 마지막 이니셜로 넣고, 개인 가장 빠름·표시. 첫 도전에 이김 = 처음 이긴 판이 진 적 없음 (뒤 판으론 못 땀),
## 한 대도 안 맞음은 아무 판에서나 따면 남음.
func test_submit_board_and_personal_best() -> void:
	var r := RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 1, 230.0, 2, 5)
	assert_int(r["rank"]).is_equal(0)
	assert_bool(r["new_best"]).is_true()
	assert_bool(r["nofall"]).is_false()
	assert_str(String(RunRecords.board(&"hansan_1592", 1)[0]["i"])).is_equal(RunRecords.default_initials())
	assert_array(RunRecords.board(&"hansan_1592", 0)).is_empty()  # 난이도마다 따로
	r = RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 1, 260.0, 0, 0)  # 느리지만 안 맞음 (첫 도전은 이미 지나감)
	assert_int(r["rank"]).is_equal(1)
	assert_bool(r["new_best"]).is_false()
	var b := RunRecords.best(&"yi_sun_sin", &"hansan_1592", 1)
	assert_float(float(b["t"])).is_equal(230.0)
	assert_bool(r["nofall"]).is_false()
	assert_bool(b["nofall"]).is_false()
	assert_bool(b["nohit"]).is_true()
	r = RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 2, 400.0, 0, 9)  # 지옥 첫 판에 이김
	assert_bool(r["nofall"]).is_true()
	assert_bool(RunRecords.best(&"yi_sun_sin", &"hansan_1592", 2)["nofall"]).is_true()
	assert_dict(RunRecords.best(&"sejong", &"hansan_1592", 1)).is_empty()  # 영웅마다 따로


## 새기기: 그 자리 이니셜을 바꾸고 마지막 이니셜로 기억. 영문 대문자 3자만.
func test_carve_sets_and_remembers_initials() -> void:
	RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 0, 200.0, 0, 3)
	assert_bool(RunRecords.carve(&"hansan_1592", 0, 0, "ㅎㅎㅅ")).is_true()
	assert_str(String(RunRecords.board(&"hansan_1592", 0)[0]["i"])).is_equal("ㅎㅎㅅ")
	assert_str(RunRecords.last_initials()).is_equal("ㅎㅎㅅ")
	for bad in ["ㅎㅎ", "ㄱㄴㄷㄹ", "ㄱ1ㄴ", "가나다"]:
		assert_bool(RunRecords.carve(&"hansan_1592", 0, 0, bad)).is_false()
	RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 0, 150.0, 0, 3)
	assert_str(String(RunRecords.board(&"hansan_1592", 0)[0]["i"])).is_equal("ㅎㅎㅅ")  # 다음 기록은 마지막 이니셜로 먼저


## 시뮬·봇 판은 남기지 않는다.
func test_sims_do_not_record() -> void:
	RunRecords.recording = false
	var r := RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 0, 100.0, 0, 0)
	assert_int(r["rank"]).is_equal(-1)
	assert_array(RunRecords.board(&"hansan_1592", 0)).is_empty()
	assert_dict(RunRecords.best(&"yi_sun_sin", &"hansan_1592", 0)).is_empty()


## 저장하고 다시 켜도 남는다. 기록 칸이 없는 옛 저장은 빈 기록 (다른 값은 그대로 읽힘).
func test_save_roundtrip_and_old_save() -> void:
	RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 2, 321.0, 1, 0)
	RunRecords.carve(&"hansan_1592", 2, 0, "XYZ")
	GameSettings.save_settings()
	GameSettings.run_records = {}
	GameSettings.load_settings()
	assert_str(String(RunRecords.board(&"hansan_1592", 2)[0]["i"])).is_equal("XYZ")
	assert_bool(RunRecords.best(&"yi_sun_sin", &"hansan_1592", 2)["nohit"]).is_true()
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "stage_records", {})
	cfg.set_value("game", "hero_id", "sejong")
	cfg.save(GameSettings.settings_path)
	GameSettings.run_records = {}
	GameSettings.load_settings()
	assert_array(RunRecords.board(&"hansan_1592", 2)).is_empty()
	assert_str(RunRecords.last_initials()).is_equal(RunRecords.default_initials())


## 결과 화면 이니셜: 글자 칸을 위로 밀면 다음 글자(46px마다), 아래로 밀면 앞 글자, "새기기"로 확인 → 기록에 새겨짐.
func test_initials_carve_swipe_and_confirm() -> void:
	var r := RunRecords.submit(&"yi_sun_sin", &"hansan_1592", 0, 200.0, 0, 3)
	r["stage"] = &"hansan_1592"
	r["level"] = 0
	var c: InitialsCarve = auto_free(InitialsCarve.make(null, r))
	c.size = Vector2(720, 1280)
	add_child(c)
	var t1 := c.tile_rect(1).get_center()
	assert_bool(c.handle_touch(0, t1, true)).is_true()
	c.handle_drag(0, t1 - Vector2(0, 100))  # 위로 두 글자
	c.handle_touch(0, t1 - Vector2(0, 100), false)
	assert_str(c.initials()).is_equal("ㄱㄴㄱ")
	var t2 := c.tile_rect(2).get_center()
	c.handle_touch(0, t2, true)
	c.handle_drag(0, t2 + Vector2(0, 50))  # 아래로 한 글자: A 앞은 Z
	c.handle_touch(0, t2 + Vector2(0, 50), false)
	assert_str(c.initials()).is_equal("ㄱㄴㅎ")
	var gap := Vector2(c.tile_rect(0).position.x, c.rect().position.y + 20.0)  # 칸 밖(제목)에서 시작한 밀기는 글자를 안 바꾼다
	c.handle_touch(0, gap, true)
	c.handle_drag(0, gap - Vector2(0, 300))
	c.handle_touch(0, gap - Vector2(0, 300), false)
	assert_str(c.initials()).is_equal("ㄱㄴㅎ")
	var b := c.button_rect().get_center()
	c.handle_touch(0, b, true)
	c.handle_touch(0, b, false)
	assert_bool(c.carved).is_true()
	assert_str(String(RunRecords.board(&"hansan_1592", 0)[0]["i"])).is_equal("ㄱㄴㅎ")
	assert_bool(c.handle_touch(0, t1, true)).is_false()  # 새긴 뒤엔 그대로
	var panel := ResultDrawer._panel(c.size)
	assert_bool(c.rect().intersects(ResultRecord.rect(panel))).is_false()  # 기록 띠와 안 겹침
	assert_float(c.rect().end.y).is_less_equal(1280.0)
	assert_float(c.button_rect().get_center().x).is_greater(360.0)  # 확인 단추는 오른쪽 (엄지)
	assert_bool(c.rect().intersects(ResultDrawer.replay_rect(c.size)) or c.rect().intersects(ResultDrawer.list_rect(c.size))).is_false()


## 전장 고르기: 그 난이도에 으뜸 다섯이 있으면 기록 줄을 누를 때 두루마리 (판은 시작하지 않음), 없으면 패를 누른 것.
func test_stage_select_record_line_opens_the_scroll() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var s0: StringName = yi.campaign.slots[0].id
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray([String(s0)])}
	GameSettings.level_cleared = {}
	GameSettings.difficulty_id = &"normal"
	var stages: Array[StageTheme] = []
	for sid in yi.campaign.ids():
		var path := "res://data/stages/%s.tres" % sid
		stages.append(load(path) if ResourceLoader.exists(path) else StageTheme.new())
		stages[-1].id = sid
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var all: Array[HeroData] = [yi]
	sel.open(yi, CampaignProgress.new(stages, GameSettings.hero_cleared), all)
	var at := StageCardRecord.rect(sel.card_rect(0)).get_center()
	assert_int(sel.what_at(at)).is_equal(0)  # 기록 없음 → 패
	RunRecords.submit(&"yi_sun_sin", s0, 0, 200.0, 0, 0)
	assert_int(sel.what_at(at)).is_equal(-100)
	var picked: Array = []
	sel.stage_picked.connect(func(id: StringName) -> void: picked.append(id))
	sel.handle_touch(0, at, true)
	sel.handle_touch(0, at, false)
	assert_bool(sel.scroll.visible).is_true()
	assert_array(picked).is_empty()
	assert_int(sel.scroll.rows.size()).is_equal(1)
	sel.handle_touch(0, at, true)
	sel.handle_touch(0, at, false)
	assert_bool(sel.scroll.visible).is_false()  # 아무 데나 누르면 말림
	assert_str(StageCardRecord.line(yi, s0, 0)).is_equal("가장 빨리 3:20")
	assert_str(StageCardRecord.line(yi, s0, 1)).is_empty()  # 어려움 기록은 따로


## 영어: 기록 글에 한글이 남지 않는다.
func test_record_texts_in_english() -> void:
	Loc.apply(Loc.EN)
	var lines := [ResultRecord.line({"t": 200.0, "f": 1, "x": 2}), Loc.t("가장 빨리 %s") % "3:20", Loc.t("첫 도전"), Loc.t("안 맞음"), Loc.t("첫 도전에 이김"), Loc.t("한 대도 안 맞음"),
		Loc.t("으뜸 다섯"), Loc.t("아직 기록이 없다"), Loc.t("새 기록"), Loc.t("으뜸 다섯 %d위 · 이름 새기기") % 1, Loc.t("새겼다"),
		Loc.t("글자 윗쪽을 누르면 다음, 아랫쪽은 앞 · 밀어도 된다"), Loc.t("새기기")]
	for line: String in lines:
		assert_object(RegEx.create_from_string(HANGUL).search(line)).override_failure_message(line).is_null()


## 전장 이름을 바꾸는 저장 옮기기가 기록 열쇠도 옮긴다.
func test_save_migration_renames_record_keys() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "run_records", {"board": {"old_stage/1": [{"t": 10.0}]}, "best": {"yi_sun_sin/old_stage/1": {"t": 10.0}}})
	SaveMigration.rename_stages(cfg, {"old_stage": "new_stage"})
	var rr: Dictionary = cfg.get_value("records", "run_records")
	assert_bool(rr["board"].has("new_stage/1")).is_true()
	assert_bool(rr["best"].has("yi_sun_sin/new_stage/1")).is_true()



## 예전 영문 이름이 있어도 읽히고, 그 위에 새기기를 열어도 죽지 않는다 (초성으로 바뀐 뒤, 12-24).
func test_old_latin_initials_stay_readable() -> void:
	GameSettings.run_records = {"board": {"hansan_1592/0": [{"i": "ABC", "t": 200.0}]}, "best": {}, "initials": "ABC"}
	assert_str(RunRecords.last_initials()).is_equal("ABC")
	assert_str(String(RunRecords.board(&"hansan_1592", 0)[0]["i"])).is_equal("ABC")
	var c: InitialsCarve = auto_free(InitialsCarve.make(null, {"stage": &"hansan_1592", "level": 0, "rank": 0}))
	assert_str(c.initials()).is_equal("ㄱㄱㄱ")  # 영문 시작 글자는 첫 초성부터
	GameSettings.run_records = {"initials": "zz9"}
	assert_str(RunRecords.last_initials()).is_equal("ㄱㄱㄱ")  # 깨진 값
	GameSettings.run_records = {"initials": 5}
	assert_str(RunRecords.last_initials()).is_equal("ㄱㄱㄱ")  # 숫자 값 (원래 시험 입력)
	GameSettings.run_records = {}
	assert_str(RunRecords.last_initials()).is_equal("ㄱㄱㄱ")


func _tap_at(p: Vector2, drag_to := Vector2.INF) -> void:
	var xf := get_tree().root.get_final_transform()
	for step in 3:
		if step == 1 and drag_to == Vector2.INF:
			continue
		var e: InputEvent
		if step == 1:
			var d := InputEventScreenDrag.new()
			d.index = 0
			d.position = xf * drag_to
			e = d
		else:
			var t := InputEventScreenTouch.new()
			t.index = 0
			t.pressed = step == 0
			t.position = xf * (p if step == 0 else (p if drag_to == Vector2.INF else drag_to))
			e = t
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame


## 진짜 입력 사건(화면 눌림·끌림)을 뷰포트로 흘려 보내도 글자가 바뀐다: 윗쪽 누름 = 다음, 아랫쪽 누름 = 앞, 끌기 = 넘김.
func test_initials_change_by_real_events_tap_and_drag() -> void:
	GameSettings.run_records = {}
	var hud := Hud.new()
	hud.state = GameState.new()
	hud.state.result = GameState.Result.DEFEAT
	add_child(auto_free(hud))
	var c: InitialsCarve = InitialsCarve.make(hud, {"stage": &"hansan_1592", "level": 0, "rank": -1})
	c.size = Vector2(720, 1280)
	hud.add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(c.shown()).is_true()
	var t0 := c.tile_rect(0)
	await _tap_at(t0.get_center() - Vector2(0, 30))  # 윗쪽
	assert_str(c.initials()).is_equal("ㄲㄱㄱ")
	await _tap_at(t0.get_center() + Vector2(0, 30))  # 아랫쪽
	assert_str(c.initials()).is_equal("ㄱㄱㄱ")
	var t1 := c.tile_rect(1).get_center()
	await _tap_at(t1, t1 - Vector2(0, 92))  # 위로 끌기 두 글자 (누름으로 또 세지 않는다)
	assert_str(c.initials()).is_equal("ㄱㄴㄱ")
