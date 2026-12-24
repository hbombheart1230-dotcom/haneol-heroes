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
