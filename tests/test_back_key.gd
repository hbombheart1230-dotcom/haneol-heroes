extends GdUnitTestSuite
## 뒤로 가기 (BackKey): 맨 위 창부터 하나씩 닫고, 닫을 것이 없으면 설정. 설정이 열린 동안 위층의 패·물음 화면은 숨는다 (SettingsCover).

const State := preload("res://tools/ui/menu_state.gd")


class FakeMain:
	extends Node
	var settings: SettingsScreen
	var coach_screen: CoachScreen
	var stage_select: StageSelect


func before_test() -> void:
	State.begin()


func after_test() -> void:
	get_tree().paused = false
	State.end()


func _main() -> FakeMain:
	var m: FakeMain = auto_free(FakeMain.new())
	add_child(m)
	m.settings = SettingsScreen.new()
	m.settings.size = Vector2(720, 1280)
	m.stage_select = StageSelect.new()
	m.stage_select.size = Vector2(720, 1280)
	m.add_child(m.stage_select)
	m.add_child(m.settings)
	SettingsCover.attach(m)
	State.clear_slots("yi_sun_sin", 3)
	m.stage_select.open(State.hero("yi_sun_sin"), CampaignProgress.new(State.stages(), GameSettings.hero_cleared), State.heroes())
	return m


func test_closes_the_top_window_first() -> void:
	var m := _main()
	var sel := m.stage_select
	sel._ask_to_buy("이 전장은 전체판에서 열립니다")
	assert_bool(sel.purchase_panel.visible).is_true()
	BackKey.press(m)
	assert_bool(sel.purchase_panel.visible).is_false()
	assert_bool(m.settings.is_open()).is_false()
	sel.press(-100)
	assert_bool(sel.scroll.visible).is_true()
	BackKey.press(m)
	assert_bool(sel.scroll.visible).is_false()
	sel.press(-2)
	assert_bool(sel.expedition).is_true()
	BackKey.press(m)
	assert_bool(sel.expedition).is_false()
	assert_bool(sel.visible).is_true()
	sel.press(StageSelectTabs.WHAT_SIDE)
	sel._ask_to_buy("적장 사냥은 전체판에서 열립니다")
	BackKey.press(m)  # 무한 갈래: 구매 창 먼저, 그다음 전장 갈래로
	assert_bool(sel.purchase_panel.visible).is_false()
	assert_bool(StageSelectTabs.side_on(sel)).is_true()
	BackKey.press(m)
	assert_bool(StageSelectTabs.side_on(sel)).is_false()
	assert_bool(m.settings.is_open()).is_false()
	BackKey.press(m)  # 닫을 것이 없다: 설정
	assert_bool(m.settings.is_open()).is_true()
	BackKey.press(m)
	assert_bool(m.settings.is_open()).is_false()


func test_worn_list_over_the_test_settings_closes_alone() -> void:
	var m := _main()
	var h := State.hero("yi_sun_sin")
	RushWorn.remember(h, "칼", {h.upgrade_pool.upgrades[0].id: 1})
	m.settings.open()
	m.settings.tests.open()
	m.settings.tests.worn.open()
	BackKey.press(m)
	assert_bool(m.settings.tests.worn.visible).is_false()
	assert_bool(m.settings.tests.is_open()).is_true()
	BackKey.press(m)
	assert_bool(m.settings.tests.is_open()).is_false()
	assert_bool(m.settings.is_open()).is_true()


## 폴드를 접고 펴면 (판 중 화면 크기 바뀜) 화면을 채우던 것들이 새 크기를 그대로 따라간다.
func test_full_screen_controls_follow_a_fold() -> void:
	var sv: SubViewport = auto_free(SubViewport.new())
	sv.size = Vector2i(720, 1680)
	add_child(sv)
	var list: Array[Control] = [LessonAsk.new(), UpgradeCards.new(), BossIntroCard.new(), CoachScreen.new(), RushWorn.new()]
	for c in list:
		sv.add_child(c)
	sv.size = Vector2i(1153, 1280)
	await get_tree().process_frame
	for c in list:
		assert_vector(c.size).override_failure_message(str(c)).is_equal(Vector2(1153, 1280))


## 패 고르는 중·물음 중에 설정을 열면 그 화면이 비켰다가 닫으면 그대로 돌아온다.
func test_settings_is_not_buried_under_cards() -> void:
	var m := _main()
	var layer := CanvasLayer.new()
	layer.layer = 5
	m.add_child(layer)
	var cards := UpgradeCards.new()
	layer.add_child(cards)
	var ups := State.hero("yi_sun_sin").upgrade_pool.upgrades
	cards.open([ups[0], ups[1], ups[2]], false, {})
	var ask := LessonAsk.new()
	layer.add_child(ask)
	ask.hide()
	m.settings.open()
	assert_bool(cards.visible).is_false()
	m.settings.close()
	assert_bool(cards.visible).is_true()
	assert_bool(ask.visible).is_false()  # 원래 닫혀 있던 것은 그대로
	assert_int(cards.choices.size()).is_equal(3)


## 이름이 써지는 중에 뒤로 가기: 설정이 닫힐 때까지 붓이 기다리고, 그 뒤에 판이 다시 움직인다 (독립 검토 12-25, 멈춘 채 굳던 것).
func test_back_while_a_name_is_written_does_not_freeze_the_game() -> void:
	var m := _main()
	var s := SealChoice.new()
	m.add_child(s)
	var u := UpgradeDef.new()
	u.title = "물결 탄 칼바람"
	u.pair = [&"dash", &"charge"] as Array[StringName]
	s.open([u] as Array[UpgradeDef], Vector2.ZERO, false, {})
	s.pick(0)
	BackKey.press(m)
	assert_bool(m.settings.is_open()).is_true()
	s.name_brush._process(5.0)
	var held := get_tree().paused and s.name_brush.busy()
	m.settings.close()
	held = held and get_tree().paused and s.name_brush.visible
	s.name_brush._process(5.0)
	var stuck := get_tree().paused
	get_tree().paused = false
	assert_bool(held).is_true()
	assert_bool(stuck or s.is_open()).is_false()


## 세 자리 연타 글씨: 커지는 동안(배율)에도 왼쪽 끝이 화면 안 (영어 "103-Hit"·한글 "103타" 마무리 크기).
func test_three_digit_combo_stays_on_screen() -> void:
	var d := ComboTextData.new()
	for vp_w: float in [720.0, 1153.0]:
		for s: String in ["103타", "103-Hit", "1024-Hit"]:
			for px: int in [d.size_max, d.finish_size]:
				for pop: float in [1.0, d.pop_scale, d.finish_pop_scale]:
					var w := ComboCounter.FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * pop
					assert_float(ComboCounter.center_x(vp_w * d.anchor.x, w) - w * 0.5).override_failure_message(s).is_greater_equal(13.9)
	assert_float(ComboCounter.center_x(122.0, 100.0)).is_equal(122.0)  # 짧은 글은 제자리


## 왼쪽 위 행동 점수 글도 화면 언어로.
func test_badge_pops_follow_the_language() -> void:
	var hangul := RegEx.create_from_string("[가-힣]")
	Loc.apply(Loc.EN)
	var badge := HeroBadge.new()
	for k: StringName in HeroBadge.LABELS:
		badge.pops.clear()
		badge.on_scored(k, 2)
		assert_object(hangul.search(badge.pops[0][0])).override_failure_message(badge.pops[0][0]).is_null()
	Loc.apply(Loc.KO)


## 무대 지도에 맞춘 겹침 그림은 겹침을 끈 구역(경복궁 월대)에서 안 보인다.
func test_stage_overlay_is_off_in_zones_that_turn_it_off() -> void:
	var st: StageTheme = load("res://data/stages/gyeongbokgung_1433.tres")
	var arena: Arena = auto_free(Arena.new())
	arena.theme = st
	add_child(arena)
	var seen := {}
	for z in st.zones:
		ZoneLook.apply(arena, z, st)
		seen[z.title] = arena.edge.visible
	assert_int(seen.values().count(true)).is_equal(0)
	st = load("res://data/stages/manchuria_395.tres")  # 겹침이 있는 무대는 켜 둔 구역에서 보인다
	arena.apply_theme(st)
	ZoneLook.apply(arena, st.zones[0], st)
	assert_bool(arena.edge.visible).is_true()
