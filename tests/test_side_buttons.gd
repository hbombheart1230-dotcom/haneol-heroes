extends GdUnitTestSuite
## 곁 모드 화면 (12-23): 전장 고르기의 단추 한 줄 (준비된 모드 이름이 다 읽힘 · 이름 아래 기록이나 짧은 설명 한 줄 · 누르면 바로 시작, 12-24),
## 결과 화면 줄 (버틴 시간·처치·바퀴, 새 기록, 잠긴 칸이면 "전체판 열기"). 고르는 창은 없다 (사용자 "굳이 선택을 두 번…").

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
	SideMode.data(SideMode.HUNT).ready = true  # 파일 값 그대로 (다음 묶음에 꺼진 채 남지 않게)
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


## 단추: 준비된 모드마다 큰 단추 하나 (하나면 줄 전체, 둘이면 나란히 · 겹치지 않음 · 높이 96 · 글씨가 다 들어감, 사용자 12-24).
func test_one_big_button_for_every_ready_mode() -> void:
	var was: bool = SideMode.data(SideMode.HUNT).ready
	SideMode.data(SideMode.HUNT).ready = false
	var row := StageSelectSide.rect(VIEW)
	assert_bool(StageSelectSide.rect_of(VIEW, 0).is_equal_approx(row)).is_true()
	SideMode.data(SideMode.HUNT).ready = true
	var a := StageSelectSide.rect_of(VIEW, 0)
	var b := StageSelectSide.rect_of(VIEW, 1)
	assert_bool(a.intersects(b)).is_false()
	assert_bool(row.encloses(a) and row.encloses(b)).is_true()
	assert_float(a.size.y).is_greater_equal(96.0)
	assert_float(a.size.x).is_equal_approx(b.size.x, 0.5)
	for en: bool in [false, true]:
		Loc.english = en
		for d in SideMode.shown():
			var px := UiStyle.fit_px(UiStyle.TITLE_FONT, Loc.t(d.title), StageSelectSide.PX, a.size.x - 28.0, 20)
			assert_int(px).is_greater_equal(34)
			assert_float(UiStyle.TITLE_FONT.get_string_size(Loc.t(d.title), HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * 0.85)).x).is_less_equal(a.size.x - 28.0)
	Loc.english = false
	assert_bool(StageSelectSide.hit(VIEW, b.get_center())).is_true()  # 짚은 단추를 기억: 그 모드가 시작한다
	assert_int(StageSelectSide.last).is_equal(1)
	assert_bool(StageSelectSide.hit(VIEW, a.get_center())).is_true()
	assert_int(StageSelectSide.last).is_equal(0)
	assert_bool(StageSelectSide.hit(VIEW, Vector2(a.end.x + StageSelectSide.GAP * 0.5, a.get_center().y))).is_false()  # 틈
	SideMode.data(SideMode.HUNT).ready = was


## 이름 아래 작은 한 줄: 기록이 없으면 짧은 설명, 있으면 으뜸 기록, 맛보기만 열렸으면 몇 칸까지, 통째로 잠겼으면 왜.
## 긴 기록·영어도 세 화면 (보통·폴드 바깥·안쪽)의 단추 안에 들어간다.
func test_small_line_under_the_name() -> void:
	SideMode.data(SideMode.HUNT).ready = true
	var e := SideMode.data(SideMode.ENDLESS)
	var h := SideMode.data(SideMode.HUNT)
	assert_str(StageSelectSide.sub_line(e, YI)).is_equal("온 전장의 적이 뒤섞여 몰려온다")
	assert_str(StageSelectSide.sub_line(h, YI)).is_equal("중장과 대장만, 갈수록 여럿이")
	var rules := FullUnlockRules.new()
	rules.enabled = true
	FullUnlock.rules_override = rules
	GameSettings.full_unlocked = false
	assert_str(StageSelectSide.sub_line(e, YI)).is_equal("전체판에서 열림")
	assert_str(StageSelectSide.sub_line(h, YI)).is_equal("전체판에서 열림")
	h.free_steps = 3  # 맛보기를 두면
	assert_str(StageSelectSide.sub_line(h, YI)).is_equal("앞 3칸까지 열림")
	h.free_steps = 0
	GameSettings.full_unlocked = true
	SideRecords.submit(e, YI.id, {"t": 754.0, "k": 1140, "r": 12})
	SideRecords.submit(h, YI.id, {"n": 9, "t": 512.0, "difficulty": DifficultyList.get_default().level_of(GameSettings.difficulty_id)})
	assert_str(StageSelectSide.sub_line(e, YI)).is_equal("최고 12:34 · 처치 1140")
	assert_str(StageSelectSide.sub_line(h, YI)).is_equal("최고 적장 9 · 8:32")
	for vp: Vector2 in [VIEW, Vector2(720, 1680), Vector2(1152, 1280)]:
		var r := StageSelectSide.rect_of(vp, 0)
		assert_bool(Rect2(Vector2.ZERO, vp).encloses(r)).is_true()
		for en: bool in [false, true]:
			Loc.english = en
			for d: SideModeData in [e, h]:
				for s: String in [StageSelectSide.sub_line(d, YI), Loc.t(d.blurb), Loc.t("앞 %d칸까지 열림") % 3, Loc.t(FullUnlock.LOCK_LABEL)]:
					var px := StageSelectSide.sub_px(s, r.size.x - 28.0)
					assert_int(px).override_failure_message(s).is_greater_equal(StageSelectSide.SUB_MIN)
					assert_float(UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x).override_failure_message(s).is_less_equal(r.size.x - 27.0)
		Loc.english = false


## 단추 줄은 전장 패와 아래 줄 사이에 있고 서로 겹치지 않는다. 패는 그만큼 위로, 위쪽 이름·성장 줄을 덮지 않는다.
func test_button_row_sits_between_cards_and_bottom_row() -> void:
	var sel := _select()
	var r := StageSelectSide.rect(VIEW)
	var last := sel.card_rect(sel.slot_count() - 1)
	assert_float(last.end.y).is_less_equal(r.position.y)
	assert_float(r.end.y).is_less_equal(sel.change_rect().position.y)
	assert_float(r.size.y).is_greater_equal(96.0)  # 큰 단추 (사용자 12-24)
	assert_float(sel.card_rect(0).position.y - 62.0 - 60.0).is_greater_equal(178.0)  # 제목 글자 위 끝이 성장 줄 아래
	assert_int(sel.what_at(StageSelectSide.rect_of(VIEW, 0).get_center())).is_equal(StageSelectSide.WHAT)
	sel.set_expedition(true)  # 원정 보기: 다른 영웅의 전장 목록이라 단추 없음
	assert_bool(StageSelectSide.shown(sel)).is_false()
	assert_int(sel.what_at(StageSelectSide.rect_of(VIEW, 0).get_center())).is_not_equal(StageSelectSide.WHAT)


## 단추를 누르면 고르는 창 없이 그 모드가 지금 영웅으로 바로 시작한다 (사용자 12-24).
func test_button_starts_the_mode_at_once() -> void:
	SideMode.data(SideMode.HUNT).ready = false
	var sel := _select()
	_tap(sel, StageSelectSide.rect(VIEW).get_center())
	assert_array(_picked).is_equal([&"survival_field"])
	assert_str(String(SideMode.active)).is_equal("endless")
	assert_bool(sel.visible).is_false()
	assert_object(sel.get_node_or_null("ModePanel")).is_null()
	assert_bool(ClassDB.class_exists(&"ModePanel") or ResourceLoader.exists("res://scripts/ui/mode_panel.gd")).is_false()


## 둘 다 보일 때: 누른 쪽 모드가 시작한다 (왼쪽 = 끝없는 싸움).
func test_each_button_starts_its_own_mode() -> void:
	SideMode.data(SideMode.HUNT).ready = true
	var sel := _select()
	_tap(sel, StageSelectSide.rect_of(VIEW, 0).get_center())
	assert_array(_picked).is_equal([&"survival_field"])
	assert_str(String(SideMode.active)).is_equal("endless")
	SideMode.stop()
	assert_bool(StageSelectSide.pick(sel, &"none")).is_false()


## 전체판에서 열리는 모드: 구매 창이 바로 뜨고, 전장 고르기는 같은 영웅으로 그대로 (닫으면 그 자리).
func test_locked_mode_opens_the_purchase_panel_at_once() -> void:
	var rules := FullUnlockRules.new()
	rules.enabled = true
	FullUnlock.rules_override = rules
	GameSettings.full_unlocked = false
	var h := SideMode.data(SideMode.HUNT)
	h.ready = true
	var sel := _select()
	_tap(sel, StageSelectSide.rect_of(VIEW, 0).get_center())
	assert_str(sel.purchase_panel.reason).is_equal("끝없는 싸움은 전체판에서 열립니다")
	sel.purchase_panel.close()
	_tap(sel, StageSelectSide.rect_of(VIEW, 1).get_center())
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.reason).is_equal("적장 사냥은 전체판에서 열립니다")
	assert_bool(sel.visible).is_true()
	assert_object(sel.hero).is_same(YI)
	assert_array(_picked).is_empty()
	assert_str(String(SideMode.active)).is_equal("")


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


## 곁 모드 판 도중에 환불되면 "다시 하기"로도 못 들어간다: 전장 목록으로 가서 구매 창. 산 사람과 잠금이 꺼진 시험판은 그대로 다시 한다.
func test_replay_after_a_refund_goes_to_the_list_and_asks_to_buy() -> void:
	var rules := FullUnlockRules.new()
	for it: Array in [[true, false, false], [true, true, true], [false, false, true]]:  # [규칙 켬, 삼, 다시 한다]
		rules.enabled = it[0]
		FullUnlock.rules_override = rules
		GameSettings.full_unlocked = it[1]
		var m: ReplayMain = auto_free(ReplayMain.new())
		m.spawner = auto_free(EnemySpawner.new())
		m.spawner.survival = SurvivalQueue.new()
		assert_bool(RunEnd.press(m, &"replay")).is_true()
		assert_int(m.restarts).is_equal(1)
		assert_str(String(SideMode.active)).is_equal("endless" if it[2] else "")
		assert_bool(GameSettings.want_stage_list).is_equal(not it[2])
		assert_bool(GameSettings.stage_picked).is_false()
		if not it[2]:
			var sel := _select()
			assert_str(sel.purchase_panel.reason).is_equal("끝없는 싸움은 전체판에서 열립니다")
		SideMode.stop()


class ReplayMain extends Node:
	var spawner: EnemySpawner
	var player: Player = null
	var run_config: RunConfig = null
	var hud: Hud = null
	var restarts := 0

	func restart() -> void:
		restarts += 1
