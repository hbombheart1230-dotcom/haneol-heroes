extends GdUnitTestSuite
## 곁 모드 화면 (12-23): 전장 고르기의 단추 한 줄 (준비된 모드 이름이 다 읽힘), 그 위에 펼치는 칸 (모드 패·이 영웅의 으뜸 기록),
## 결과 화면 줄 (버틴 시간·처치·바퀴, 새 기록, 잠긴 칸이면 "전체판 열기"). 새 화면 층 없이 전장 고르기 위의 칸.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const VIEW := Vector2(720, 1280)

var _old := []
var _picked: Array = []


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.run_records, RunRecords.recording, GameSettings.stage_id, GameSettings.stage_picked,
		GameSettings.want_stage_list, GameSettings.full_unlocked, GameSettings.replay_start]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.run_records = {}
	RunRecords.recording = true
	SideMode.active = &""
	SideMode.ask_buy = &""
	_picked = []


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old[0]
	GameSettings.run_records = _old[1]
	RunRecords.recording = _old[2]
	GameSettings.stage_id = _old[3]
	GameSettings.stage_picked = _old[4]
	GameSettings.want_stage_list = _old[5]
	GameSettings.full_unlocked = _old[6]
	GameSettings.replay_start = _old[7]
	FullUnlock.rules_override = null
	SideMode.data(SideMode.HUNT).ready = false
	SideMode.active = &""
	SideMode.ask_buy = &""


func _select() -> StageSelect:
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = VIEW
	add_child(sel)
	sel.open(YI, CampaignProgress.new([], {}), [YI, load("res://data/heroes/sejong.tres") as HeroData])
	sel.stage_picked.connect(func(id: StringName) -> void: _picked.append(id))
	return sel


func _tap(sel: StageSelect, pos: Vector2) -> void:
	sel.handle_touch(0, pos, true)
	sel.handle_touch(0, pos, false)


## 단추 글: 준비된 모드가 하나면 그 이름, 둘이면 둘 다 (메인 12-23).
func test_button_reads_every_ready_mode() -> void:
	var was: bool = SideMode.data(SideMode.HUNT).ready
	SideMode.data(SideMode.HUNT).ready = false
	assert_str(StageSelectSide.label()).is_equal("끝없는 싸움")
	SideMode.data(SideMode.HUNT).ready = true
	assert_str(StageSelectSide.label()).is_equal("끝없는 싸움 · 적장 사냥")
	var r := StageSelectSide.rect(VIEW)
	assert_int(UiStyle.fit_px(UiStyle.TITLE_FONT, StageSelectSide.label(), StageSelectSide.PX, r.size.x - 32.0, 18)).is_greater_equal(24)
	SideMode.data(SideMode.HUNT).ready = was


## 단추 줄은 전장 패와 아래 줄 사이에 있고 서로 겹치지 않는다. 패는 그만큼 위로, 위쪽 이름·성장 줄을 덮지 않는다.
func test_button_row_sits_between_cards_and_bottom_row() -> void:
	var sel := _select()
	var r := StageSelectSide.rect(VIEW)
	var last := sel.card_rect(sel.slot_count() - 1)
	assert_float(last.end.y).is_less_equal(r.position.y)
	assert_float(r.end.y).is_less_equal(sel.change_rect().position.y)
	assert_float(r.size.y).is_greater_equal(60.0)  # 손가락 닿는 높이
	assert_float(sel.card_rect(0).position.y - 62.0 - 60.0).is_greater_equal(178.0)  # 제목 글자 위 끝이 성장 줄 아래
	assert_int(sel.what_at(r.get_center())).is_equal(StageSelectSide.WHAT)
	sel.set_expedition(true)  # 원정 보기: 다른 영웅의 전장 목록이라 단추 없음
	assert_bool(StageSelectSide.shown(sel)).is_false()
	assert_int(sel.what_at(r.get_center())).is_not_equal(StageSelectSide.WHAT)


## 단추 → 칸이 펼쳐지고 → 끝없는 싸움 패를 누르면 그 전장으로 판이 시작된다 (모드가 켜짐). 칸 밖을 누르면 닫힌다.
func test_panel_opens_and_starts_endless() -> void:
	var sel := _select()
	_tap(sel, StageSelectSide.rect(VIEW).get_center())
	var p := StageSelectSide.panel(sel)
	assert_object(p).is_not_null()
	assert_bool(p.visible).is_true()
	assert_int(p.modes.size()).is_equal(1)  # 적장 사냥은 준비되기 전엔 안 보인다
	assert_str(p.record_line(p.modes[0])).is_equal("아직 기록 없음")
	_tap(sel, Vector2(10, 10))  # 칸 밖
	assert_bool(p.visible).is_false()
	assert_bool(sel.visible).is_true()
	assert_array(_picked).is_empty()
	SideRecords.submit(SideMode.data(SideMode.ENDLESS), YI.id, {"t": 232.4, "k": 140, "r": 3})
	_tap(sel, StageSelectSide.rect(VIEW).get_center())
	assert_str(p.record_line(p.modes[0])).is_equal("으뜸: 버틴 시간 3:52   ·   처치 140   ·   3바퀴")
	_tap(sel, sel.card_rect(0).get_center() if not p.card_rect(0).has_point(sel.card_rect(0).get_center()) else Vector2(10, 10))
	assert_array(_picked).is_empty()  # 칸이 떠 있는 동안 밑의 전장 패는 안 눌린다
	_tap(sel, StageSelectSide.rect(VIEW).get_center()) if not p.visible else null
	_tap(sel, p.card_rect(0).get_center())
	assert_array(_picked).is_equal([&"survival_field"])
	assert_str(String(SideMode.active)).is_equal("endless")
	assert_bool(sel.visible).is_false()


## 전체판이 없으면: 끝없는 싸움은 그대로 열리고, 적장 사냥은 앞 몇 칸만 열렸다고 적는다.
func test_lock_lines() -> void:
	var rules := FullUnlockRules.new()
	rules.enabled = true
	FullUnlock.rules_override = rules
	GameSettings.full_unlocked = false
	SideMode.data(SideMode.HUNT).ready = true
	var p: ModePanel = auto_free(ModePanel.new())
	p.size = VIEW
	add_child(p)
	p.open(YI)
	assert_int(p.modes.size()).is_equal(2)
	assert_str(p.lock_line(p.modes[0])).is_equal("")
	assert_str(p.lock_line(p.modes[1])).is_equal("3번째까지 열림 · 그 뒤는 전체판")
	assert_bool(p.card_rect(0).intersects(p.card_rect(1))).is_false()
	assert_bool(p.paper_rect().encloses(p.card_rect(1))).is_true()


## 결과 화면 줄: 값 한 줄, 새 기록이면 "새 기록!", 아니면 으뜸 기록. 잠긴 칸에서 멈췄으면 "전체판 열기" 단추가 생긴다.
func test_result_lines() -> void:
	var hud: Hud = auto_free(Hud.new())
	hud.size = VIEW
	assert_bool(SideResult.on(hud)).is_false()
	hud.side_result = {"mode": SideMode.ENDLESS, "values": {"t": 343.8, "k": 931, "r": 5}, "new": true, "best": {"t": 343.8, "k": 931, "r": 5}, "before": {}}
	assert_bool(SideResult.on(hud)).is_true()
	assert_str(SideResult.title(hud)).is_equal("쓰러졌다")
	assert_str(SideResult.stats(hud)).is_equal("버틴 시간 5:43   ·   처치 931   ·   5바퀴")
	assert_str(SideResult.record_line(hud)).is_equal("새 기록!")
	hud.side_result["new"] = false
	hud.side_result["best"] = {"t": 400.0, "k": 1000, "r": 6}
	assert_str(SideResult.record_line(hud)).is_equal("으뜸: 버틴 시간 6:40   ·   처치 1000   ·   6바퀴")
	var buy := SideResult.buy_rect(VIEW).get_center()
	assert_str(String(RunEnd.action_at(VIEW, buy, hud))).is_equal("")  # 잠긴 판이 아니면 그 자리는 단추가 아니다
	hud.side_result["values"]["locked"] = true
	assert_str(SideResult.record_line(hud)).is_equal("다음은 전체판에서 열림")
	assert_str(String(RunEnd.action_at(VIEW, buy, hud))).is_equal("buy")
	assert_bool(SideResult.buy_rect(VIEW).intersects(ResultDrawer.list_rect(VIEW))).is_false()
	assert_str(String(RunEnd.action_at(VIEW, ResultDrawer.list_rect(VIEW).get_center(), hud))).is_equal("list")


## "다시 하기": 곁 모드 판은 덤 패(다시 하기 패) 없이 같은 모드로. 보통 판은 건드리지 않는다.
func test_replay_keeps_the_mode_without_a_bonus_card() -> void:
	var m: Variant = auto_free(preload("res://tests/test_side_modes.gd").FakeMain.new())
	m.spawner = auto_free(EnemySpawner.new())
	GameSettings.replay_start = true
	SideMode.replay(m)
	assert_bool(GameSettings.replay_start).is_true()  # 보통 판
	assert_str(String(SideMode.active)).is_equal("")
	m.spawner.survival = SurvivalQueue.new()
	SideMode.replay(m)
	assert_bool(GameSettings.replay_start).is_false()
	assert_str(String(SideMode.active)).is_equal("endless")


## 결과 화면 "전체판 열기"로 전장 목록에 오면 구매 창이 한 번 뜬다.
func test_buy_from_result_opens_the_purchase_panel_once() -> void:
	SideMode.ask_buy = SideMode.HUNT
	var sel := _select()
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(String(SideMode.ask_buy)).is_equal("")
