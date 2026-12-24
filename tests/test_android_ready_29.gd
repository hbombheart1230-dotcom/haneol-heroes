extends GdUnitTestSuite
## 안드로이드 출시 점검 (12-24): 출시 판에는 개발 수치가 없다 · 화면 꺼짐 막기는 싸우는 동안만.


func test_release_settings_hide_dev_stats() -> void:
	assert_bool(SettingsScreen.rows_for(true).has(&"stats")).is_true()
	assert_bool(SettingsScreen.rows_for(false).has(&"stats")).is_false()
	assert_int(SettingsScreen.rows_for(false).size()).is_equal(SettingsScreen.ALL_ROWS.size() - 1)


## 시험판에서 켜 둔 저장을 출시 판이 이어받아도 꺼진다 (줄이 없어 끌 수도 없으므로).
func test_release_ignores_saved_dev_stats() -> void:
	assert_bool(GameSettings.dev_stats(true, false)).is_false()
	assert_bool(GameSettings.dev_stats(true, true)).is_true()
	assert_bool(GameSettings.dev_stats(false, true)).is_false()


func test_screen_stays_on_only_while_fighting_or_video() -> void:
	assert_bool(ScreenAwake.wants(true, false, false)).is_true()
	assert_bool(ScreenAwake.wants(true, true, false)).is_false()  # 설정·패 고르기로 멈춤
	assert_bool(ScreenAwake.wants(false, false, false)).is_false()  # 전장 목록·결과
	assert_bool(ScreenAwake.wants(false, true, true)).is_true()  # 여는 영상
	assert_bool(ScreenAwake.held(false, ScreenAwake.LINGER_MS - 1)).is_true()
	assert_bool(ScreenAwake.held(false, ScreenAwake.LINGER_MS)).is_false()


class FakeMain extends Node:
	var state: GameState
	var waiting_pick := false
	var opening_video: Control


func test_node_lets_the_screen_sleep_on_menus() -> void:
	var m: FakeMain = auto_free(FakeMain.new())
	add_child(m)
	var w := ScreenAwake.attach(m)
	w._last_wanted = Time.get_ticks_msec() - ScreenAwake.LINGER_MS  # 싸움이 끝난 지 한참
	w._process(0.0)
	assert_bool(ScreenAwake.is_on()).is_false()
	m.state = GameState.new(60.0)
	w._process(0.0)
	assert_bool(ScreenAwake.is_on()).is_true()
