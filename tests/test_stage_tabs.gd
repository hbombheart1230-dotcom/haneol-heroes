extends GdUnitTestSuite
## 전장 고르기의 두 갈래 전장 | 무한 (사용자 12-25): 한 번 눌러 바뀜, 앱이 켜져 있는 동안 기억, 서로의 패가 안 눌림,
## 아래 줄은 그대로, 붓 점은 처음 한 번, 자리가 어느 화면에서도 안 겹침. 무한 갈래 패의 시작·잠금은 test_side_buttons.

const State := preload("res://tools/ui/menu_state.gd")
const VIEWS: Array[Vector2] = [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1680), Vector2(1153, 1280), Vector2(960, 1280)]

var _picked: Array = []


func before_test() -> void:
	State.begin()
	_picked = []


func after_test() -> void:
	State.end()


func _select(vp: Vector2 = VIEWS[0], wins: int = 1) -> StageSelect:
	State.clear_slots("yi_sun_sin", wins)
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = vp
	add_child(sel)
	sel.stage_picked.connect(func(id: StringName) -> void: _picked.append(id))
	_open(sel)
	return sel


func _open(sel: StageSelect) -> void:
	sel.open(State.hero("yi_sun_sin"), CampaignProgress.new(State.stages(), GameSettings.hero_cleared), State.heroes())


func _tap(sel: StageSelect, pos: Vector2) -> void:
	sel.handle_touch(0, pos, true)
	sel.handle_touch(0, pos, false)


func _tab(sel: StageSelect, i: int) -> void:
	_tap(sel, StageSelectTabs.rect(sel._vp(), i).get_center())


func test_one_tap_switches_and_only_that_side_can_be_pressed() -> void:
	var sel := _select()
	assert_bool(StageSelectTabs.side_on(sel)).is_false()  # 켜면 전장
	var card := sel.card_rect(0).position + Vector2(100, 60)
	var mode := StageSelectSide.rect_of(sel._vp(), 0).get_center()
	assert_int(sel.what_at(card)).is_equal(0)
	assert_int(sel.what_at(mode)).is_not_equal(StageSelectSide.WHAT)
	_tab(sel, 1)
	assert_bool(StageSelectTabs.side_on(sel)).is_true()
	assert_array(_picked).is_empty()  # 갈래만 바뀐다
	for i in sel.slot_count():  # 전장 패·인장·기록 줄은 무한 갈래에서 안 눌린다
		for at: Vector2 in [sel.card_rect(i).position + Vector2(100, 60), StageCardSeal.rect(sel.card_rect(i)).get_center(), StageCardRecord.rect(sel.card_rect(i)).get_center()]:
			assert_bool(sel.what_at(at) in [StageSelectSide.WHAT, StageSelectSide.WHAT - 1, -99]).is_true()
	_tab(sel, 1)  # 고른 갈래를 또 눌러도 그대로
	assert_bool(StageSelectTabs.side_on(sel)).is_true()
	_tab(sel, 0)
	assert_bool(StageSelectTabs.side_on(sel)).is_false()
	_tap(sel, card)
	assert_array(_picked).is_equal([State.hero("yi_sun_sin").campaign.slots[0].id])


## 판을 하고 돌아와도 (목록을 새로 열어도) 보던 갈래. (껐다 켜면 전장: LockRig._launch가 도는 test_lock_story.)
func test_side_is_remembered_until_the_app_closes() -> void:
	var sel := _select()
	_tab(sel, 1)
	_open(sel)
	assert_bool(StageSelectTabs.side_on(sel)).is_true()
	assert_bool(StageSelectTabs.side_on(_select())).is_true()  # 장면을 새로 열어도


func test_bottom_row_works_on_both_sides() -> void:
	var sel := _select(VIEWS[0], 3)
	for i in 2:
		_tab(sel, i)
		assert_int(sel.what_at(sel.change_rect().get_center())).is_equal(-1)
		assert_int(sel.what_at(sel.expedition_rect().get_center())).is_equal(-2)
		assert_int(sel.what_at(DifficultyPick.rect(sel._vp()).get_center())).is_equal(-4)
	_tap(sel, DifficultyPick.rect(sel._vp()).get_center())
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	assert_bool(StageSelectTabs.side_on(sel)).is_true()
	_tap(sel, sel.expedition_rect().get_center())  # 원정은 전장의 일: 갈래 단추가 없고, "내 전장"은 전장 갈래로
	assert_bool(sel.expedition).is_true()
	assert_bool(StageSelectTabs.shown(sel)).is_false()
	assert_bool(sel.what_at(StageSelectTabs.rect(sel._vp(), 1).get_center()) in [StageSelectTabs.WHAT_SIDE, StageSelectTabs.WHAT_STAGES]).is_false()
	assert_int(sel.what_at(sel.next_rect().get_center())).is_equal(-3)
	_tap(sel, sel.change_rect().get_center())
	assert_bool(sel.expedition).is_false()
	assert_bool(StageSelectTabs.side_on(sel)).is_false()


## 적장 사냥의 기록 줄은 난이도 단추와 상관없이 하나 (12-26).
func test_hunt_record_line_is_one_for_all_difficulties() -> void:
	var sel := _select(VIEWS[0], 1)
	var h := SideMode.data(SideMode.HUNT)
	SideRecords.submit(h, sel.hero.id, {"n": 2, "t": 90.0, "difficulty": 0})
	SideRecords.submit(h, sel.hero.id, {"n": 14, "t": 100.0, "difficulty": 2})
	for id: StringName in [&"normal", &"hell"]:
		GameSettings.difficulty_id = id
		assert_str(StageSelectSide.sub_line(h, sel.hero, sel.progress)).is_equal("최고 적장 14 · 1:40")


## 붓 점은 무한 갈래를 처음 눌러 볼 때까지만, 그리고 저장에 남는다.
func test_new_dot_goes_away_after_the_first_look() -> void:
	var sel := _select()
	assert_bool(StageSelectTabs.fresh()).is_true()
	_tab(sel, 0)
	assert_bool(StageSelectTabs.fresh()).is_true()
	_tab(sel, 1)
	assert_bool(StageSelectTabs.fresh()).is_false()
	GameSettings.hints_seen = PackedStringArray()
	GameSettings.load_settings()
	assert_bool(StageSelectTabs.fresh()).is_false()


## 자리: 위 이름·성장 줄, 갈래 단추, 패, 난이도 안내 줄, 아래 줄이 어느 화면에서도 안 겹친다. 시험판 "대장 바로"와도.
func test_nothing_overlaps_on_any_screen() -> void:
	for vp in VIEWS:
		for test_build: bool in [false, true]:
			HitRecordLog.force = test_build
			var sel := _select(vp)
			var a := StageSelectTabs.rect(vp, 0)
			var b := StageSelectTabs.rect(vp, 1)
			var why := "%s %s" % [vp, test_build]
			assert_bool(a.intersects(b)).override_failure_message(why).is_false()
			assert_float(a.position.y).override_failure_message(why).is_greater_equal(StageSelect.HEAD.y + StageSelect.HEAD_R + 8.0)  # 초상·성장 줄 아래
			assert_float(minf(a.size.x, a.size.y)).override_failure_message(why).is_greater_equal(84.0)  # 손가락 크기
			assert_float(b.end.x).override_failure_message(why).is_less_equal(vp.x - 23.0)
			assert_float(sel.card_rect(0).position.y - a.end.y).override_failure_message(why).is_greater_equal(40.0)  # 안내 한 줄
			for r: Rect2 in [StageSelectRush.rect(vp), StageSelectRush.path_rect(vp)]:
				if StageSelectRush.shown():
					assert_bool(b.intersects(r) or a.intersects(r)).override_failure_message(why).is_false()
			var last := sel.card_rect(sel.slot_count() - 1)
			assert_float(last.end.y).override_failure_message(why).is_less_equal(sel.change_rect().position.y - 30.0)
			assert_bool(StageSelectSide.rect(vp).is_equal_approx(sel.card_rect(0).merge(last))).override_failure_message(why).is_true()
			assert_float(sel.card_rect(0).size.y).override_failure_message(why).is_greater(StageSelect.CARD_H)  # 빠진 단추 줄만큼 넉넉히
			sel.expedition = true
			assert_float(sel.card_rect(0).size.y).is_equal(StageSelect.CARD_H)  # 원정 보기는 예전 그대로
	HitRecordLog.force = false


## 커진 패 안의 줄: 두 번 불러도 같고 패 안에 있다. 그림은 비율 그대로 잘린다.
func test_card_core_and_cover() -> void:
	var card := Rect2(24, 300, 672, 260)
	var c := StageCardDrawer.core(card)
	assert_bool(card.encloses(c)).is_true()
	assert_bool(StageCardDrawer.core(c).is_equal_approx(c)).is_true()
	assert_bool(card.encloses(StageCardSeal.rect(card)) and card.encloses(StageCardRecord.rect(card))).is_true()
	for lines in [1, 2]:  # 글 묶음: 줄 수·기록 줄에 맞춰 세로 가운데, 안쪽 금선(9)에 안 닿고 기록 줄은 누를 자리 안
		for record: bool in [false, true]:
			var ys := StageCardDrawer.base_y(c, lines, record)
			var top := ys[0] - StageCardDrawer.HEAD_UP
			var end: float = (ys[3] if record else ys[2] + StageCardDrawer.LINE_STEP * (lines - 1)) + StageCardDrawer.FOOT
			assert_float(top - c.position.y).is_greater(9.0)
			assert_float(absf((top + end) * 0.5 - c.get_center().y)).is_less_equal(1.0)
			var tap := StageCardRecord.rect(card)
			assert_bool(not record or (tap.position.y <= ys[3] - 20.0 and tap.end.y >= ys[3] + 4.0)).is_true()
	for box: Vector2 in [Vector2(660, 370), Vector2(530, 770), Vector2(178, 240)]:
		var s := StageCardDrawer.cover(Vector2(1024, 1536), box, Vector2(0.9, 0.1))
		assert_float(s.size.x / s.size.y).is_equal_approx(box.x / box.y, 0.01)
		assert_bool(Rect2(0, 0, 1024.5, 1536.5).encloses(s)).is_true()
