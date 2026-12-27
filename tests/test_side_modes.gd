extends GdUnitTestSuite
## 곁 모드 뼈대 (12-23): 끝없는 싸움·적장 사냥이 같이 쓰는 모드 자료·기록·잠금. 화면 없이 로직만.
## 기록은 있는 저장 칸 안 "side" (옛 저장 그대로), 끝없는 싸움 = 긴 시간 → 처치 수, 적장 사냥 = 이긴 칸 → 짧은 시간.

const HANGUL := "[가-힣]"

var _old := []


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.run_records, RunRecords.recording, GameSettings.stage_id, GameSettings.stage_picked,
		GameSettings.want_stage_list, GameSettings.full_unlocked]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.run_records = {}
	RunRecords.recording = true
	SideMode.active = &""


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old[0]
	GameSettings.run_records = _old[1]
	RunRecords.recording = _old[2]
	GameSettings.stage_id = _old[3]
	GameSettings.stage_picked = _old[4]
	GameSettings.want_stage_list = _old[5]
	GameSettings.full_unlocked = _old[6]
	FullUnlock.rules_override = null
	SideMode.active = &""


func _lock_on() -> void:
	var r := FullUnlockRules.new()
	r.enabled = true
	FullUnlock.rules_override = r
	GameSettings.full_unlocked = false


func test_mode_data() -> void:
	var e := SideMode.data(SideMode.ENDLESS)
	var h := SideMode.data(SideMode.HUNT)
	assert_object(e).is_not_null()
	assert_object(h).is_not_null()
	assert_str(e.title).is_equal("끝없는 싸움")
	assert_str(h.title).is_equal("적장 사냥")
	assert_int(h.free_steps).is_equal(0)  # 둘 다 전부 전체판 (사용자 12-25)
	assert_int(e.free_steps).is_equal(0)
	assert_bool(e.free or h.free).is_false()
	assert_object(load("res://data/stages/%s.tres" % e.stage_id)).is_not_null()
	var rx := RegEx.create_from_string("[A-Za-z]")
	for d: SideModeData in [e, h]:  # 화면 글에 외래어·영문 없음 ({값} 자리 빼고)
		for s: String in [d.title, d.blurb, d.end_title, RegEx.create_from_string("\\{[a-z]+\\}").sub(d.line, "", true)]:
			assert_object(rx.search(s)).override_failure_message(s).is_null()
	assert_that(SideMode.data(&"none")).is_null()


## 준비 안 된 모드는 들어가는 화면에 안 보이고 시작도 안 된다.
func test_only_ready_modes_are_shown() -> void:
	var ids := SideMode.shown().map(func(d: SideModeData) -> StringName: return d.id)
	assert_array(ids).contains([SideMode.ENDLESS])
	var hunt := SideMode.data(SideMode.HUNT)
	assert_bool(ids.has(SideMode.HUNT)).is_equal(hunt.ready)
	var hero := HeroData.new()
	hero.id = &"yi_sun_sin"
	var was := hunt.ready
	hunt.ready = false
	assert_bool(SideMode.start(SideMode.HUNT, hero)).is_false()
	assert_that(SideMode.active).is_equal(&"")
	hunt.ready = was


func test_start_sets_the_stage_and_stop_clears() -> void:
	var hero := HeroData.new()
	hero.id = &"sejong"
	assert_bool(SideMode.start(SideMode.ENDLESS, hero)).is_true()
	assert_that(SideMode.active).is_equal(SideMode.ENDLESS)
	assert_that(GameSettings.stage_id).is_equal(&"survival_field")
	assert_bool(GameSettings.stage_picked).is_true()
	assert_bool(GameSettings.want_stage_list).is_false()
	SideMode.stop()
	assert_that(SideMode.active).is_equal(&"")
	var d := SideModeData.new()
	d.stage_id = &"a"
	d.stage_by_hero = {"sejong": "b"}
	assert_that(d.stage_for(&"sejong")).is_equal(&"b")
	assert_that(d.stage_for(&"yi_sun_sin")).is_equal(&"a")


## 끝없는 싸움: 더 오래 버틴 판이 앞, 같으면 처치가 많은 판.
func test_endless_longer_then_more_kills() -> void:
	var d := SideMode.data(SideMode.ENDLESS)
	assert_bool(d.better({"t": 200.0, "k": 10}, {})).is_true()
	assert_bool(d.better({}, {})).is_false()
	assert_bool(d.better({"t": 200.0, "k": 10}, {"t": 180.0, "k": 99})).is_true()
	assert_bool(d.better({"t": 180.0, "k": 99}, {"t": 200.0, "k": 10})).is_false()
	assert_bool(d.better({"t": 200.0, "k": 11}, {"t": 200.0, "k": 10})).is_true()
	assert_bool(d.better({"t": 200.0, "k": 10}, {"t": 200.0, "k": 10})).is_false()
	var r := SideRecords.submit(d, &"yi_sun_sin", {"t": 232.4, "k": 140, "r": 3, "note": "x"})
	assert_bool(bool(r["new"])).is_true()
	assert_dict(SideRecords.best(SideMode.ENDLESS, &"yi_sun_sin")).is_equal({"t": 232.4, "k": 140, "r": 3})
	r = SideRecords.submit(d, &"yi_sun_sin", {"t": 100.0, "k": 500, "r": 1})
	assert_bool(bool(r["new"])).is_false()
	assert_float(float(r["best"]["t"])).is_equal(232.4)
	assert_dict(SideRecords.best(SideMode.ENDLESS, &"sejong")).is_empty()  # 영웅마다 따로
	var line := d.line_for(SideRecords.best(SideMode.ENDLESS, &"yi_sun_sin"))
	assert_str(line).contains("3:52")
	assert_str(line).contains("140")
	assert_str(line).not_contains("{")
	assert_str(d.line_for({})).is_empty()


## 적장 사냥: 이긴 칸이 많은 판이 앞, 같으면 더 빨리 끝낸 판. 영웅마다 하나 (12-26), 예전 난이도별 기록은 지우지 않고 가장 큰 것을 잇는다.
func test_hunt_more_steps_then_shorter() -> void:
	var d := SideMode.data(SideMode.HUNT)
	assert_bool(d.better({"n": 4, "t": 900.0}, {"n": 3, "t": 100.0})).is_true()
	assert_bool(d.better({"n": 3, "t": 100.0}, {"n": 4, "t": 900.0})).is_false()
	assert_bool(d.better({"n": 4, "t": 300.0}, {"n": 4, "t": 400.0})).is_true()
	assert_bool(d.better({"n": 4, "t": 400.0}, {"n": 4, "t": 300.0})).is_false()
	SideRecords._root()["hunt/sejong/0"] = {"n": 3, "t": 410.0}  # 12-26 전의 기록들
	SideRecords._root()["hunt/sejong/1"] = {"n": 5, "t": 700.0}
	for level in 3:
		assert_dict(SideRecords.best(SideMode.HUNT, &"sejong", level)).is_equal({"n": 5, "t": 700.0})
	var r := SideRecords.submit(d, &"sejong", {"mode": &"hunt", "hero": &"sejong", "difficulty": 0, "n": 4, "t": 90.0, "locked": true, "note": "x"})
	assert_bool(bool(r["new"])).is_false()  # 예전 으뜸보다 못하다
	r = SideRecords.submit(d, &"sejong", {"difficulty": 2, "n": 6, "t": 900.0, "note": "x"})
	assert_bool(bool(r["new"])).is_true()
	assert_dict(r["before"]).is_equal({"n": 5, "t": 700.0})
	assert_dict(SideRecords.best(SideMode.HUNT, &"sejong", 0)).is_equal({"n": 6, "t": 900.0})
	assert_dict(SideRecords._root()["hunt/sejong/0"]).is_equal({"n": 3, "t": 410.0})  # 옛 기록은 남아 있다
	assert_dict(SideRecords.best(SideMode.ENDLESS, &"sejong")).is_empty()  # 모드마다 따로
	assert_str(d.line_for({"n": 3, "t": 410.0})).contains("6:50")
	assert_that(SideMode.flow(SideMode.ENDLESS)).is_null()  # 끝없는 싸움은 전장을 그냥 연다


## 저장: 옛 저장(곁 모드 칸 없음)은 그대로 읽히고, 새 기록은 껐다 켜도 남는다. 평소 기록 칸은 건드리지 않는다.
func test_save_keeps_old_records_and_side_ones() -> void:
	GameSettings.run_records = {"yi_sun_sin/hansan_1592": {"level": 7, "time": 201.0}, "board": {"hansan_1592/0": [{"i": "AAA", "t": 201.0}]}}
	assert_dict(SideRecords.best(SideMode.ENDLESS, &"yi_sun_sin")).is_empty()
	SideRecords.submit(SideMode.data(SideMode.ENDLESS), &"yi_sun_sin", {"t": 300.0, "k": 77, "r": 4})
	GameSettings.save_settings()
	GameSettings.run_records = {}
	GameSettings.load_settings()
	assert_float(float(SideRecords.best(SideMode.ENDLESS, &"yi_sun_sin")["t"])).is_equal(300.0)
	assert_int(int(GameSettings.run_records["yi_sun_sin/hansan_1592"]["level"])).is_equal(7)
	assert_int((GameSettings.run_records["board"]["hansan_1592/0"] as Array).size()).is_equal(1)
	assert_int(RunRecords.board(&"hansan_1592", 0).size()).is_equal(1)


## 시뮬·봇 판은 기록하지 않는다.
func test_bots_do_not_record() -> void:
	RunRecords.recording = false
	var r := SideRecords.submit(SideMode.data(SideMode.ENDLESS), &"yi_sun_sin", {"t": 300.0, "k": 77, "r": 4})
	assert_bool(bool(r["new"])).is_false()
	assert_dict(SideRecords.best(SideMode.ENDLESS, &"yi_sun_sin")).is_empty()


## 잠금: 둘 다 전체판이 있어야 들어간다 (사용자 12-25 "무한 웨이브는 전부 유료지"). 시험판(규칙 꺼짐)은 다 열림.
func test_locks() -> void:
	var hero := HeroData.new()
	hero.id = &"yi_sun_sin"
	SideMode.data(SideMode.HUNT).ready = true
	for m: StringName in SideMode.ORDER:
		assert_bool(SideMode.locked(m) or SideMode.step_locked(m, 8)).is_false()  # 잠금 규칙이 꺼진 판 (시험판 기본)
	_lock_on()
	for m: StringName in SideMode.ORDER:
		assert_bool(SideMode.locked(m)).is_true()
		assert_bool(SideMode.step_locked(m, 0)).is_true()
		assert_bool(SideMode.start(m, hero)).is_false()
		assert_that(SideMode.active).is_equal(&"")
	GameSettings.full_unlocked = true
	for m: StringName in SideMode.ORDER:
		assert_bool(SideMode.locked(m) or SideMode.step_locked(m, 8)).is_false()
		assert_bool(SideMode.start(m, hero)).is_true()
		SideMode.stop()


class FakeMain extends Node:
	var spawner: EnemySpawner
	var hud: Node = null
	var player: Node = null


## 켜 둔 모드가 남아도 (도중에 그만둠 등) 보통 전장 판은 보통 판이다: 곁 모드로 읽히지 않고 평소 기록 길로 간다 (메인 12-23).
func test_a_leftover_mode_never_leaks_into_a_normal_stage() -> void:
	var m: FakeMain = auto_free(FakeMain.new())
	m.spawner = auto_free(EnemySpawner.new())
	for stale: StringName in [SideMode.ENDLESS, SideMode.HUNT, &"none"]:
		SideMode.active = stale
		assert_that(SideMode.of(m)).override_failure_message(String(stale)).is_equal(&"")
		assert_bool(SideMode.on_run_end(m)).override_failure_message(String(stale)).is_false()
	SideMode.active = SideMode.ENDLESS
	GameSettings.back_to_stage_list()  # 판 중 "전장 나가기"·결과 "전장 목록"
	assert_that(SideMode.active).is_equal(&"")
	assert_bool(GameSettings.stage_picked).is_false()
	m.spawner.survival = SurvivalQueue.new()  # 끝없는 싸움 전장은 켜 둔 값이 없어도 그 모드 (시뮬·재기)
	assert_that(SideMode.of(m)).is_equal(SideMode.ENDLESS)


class StageMain extends Node:
	var stages: Array[StageTheme] = []
	var player: Node = null


## 끝없는 싸움 전장은 캠페인 목록에 없다: 모드를 켜고 고른 판에만 목록에 들어가 그 전장이 열린다 (안 그러면 영웅 1장으로 되돌아감).
## 모드가 꺼져 있으면 목록을 건드리지 않는다.
func test_side_stage_joins_the_list_only_for_its_run() -> void:
	var m: StageMain = auto_free(StageMain.new())
	GameSettings.stage_id = &"survival_field"
	GameSettings.stage_picked = true
	SideMode.ensure_stage(m.stages)  # 꺼짐
	assert_int(m.stages.size()).is_equal(0)
	SideMode.active = SideMode.ENDLESS
	GameSettings.stage_id = &"hansan_1592"  # 그 모드의 전장이 아님
	SideMode.ensure_stage(m.stages)
	assert_int(m.stages.size()).is_equal(0)
	GameSettings.stage_id = &"survival_field"
	assert_that(RunPick.run_stage_id(m)).is_equal(&"survival_field")
	assert_int(m.stages.size()).is_equal(1)
	assert_that(RunPick.run_stage_id(m)).is_equal(&"survival_field")
	assert_int(m.stages.size()).is_equal(1)  # 다시 불러도 한 번만
