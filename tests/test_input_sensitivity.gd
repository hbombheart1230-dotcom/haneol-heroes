extends GdUnitTestSuite
## 설정 "내닫기 감도"·"기 모으기 시작" (사용자 12-16): 둔감·보통·민감 세 단계.
## 보통 = 지금까지의 값, 값은 data/input/sensitivity.tres, 저장·읽기, 설정 화면에서 돌기, 튕김 기준·모으기 시작에 바로 먹음, 시뮬은 늘 보통.

var _old_path := ""


func before_test() -> void:
	_old_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.settings_path))
	InputSensitivity.pin_normal()
	InputSensitivity.unpin()  # 이 묶음은 설정 값이 판정에 먹는지 본다


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.settings_path))
	GameSettings.settings_path = _old_path
	InputSensitivity.pin_normal()


func test_data_matches_the_three_steps() -> void:
	var d := InputSensitivity.DATA
	assert_int(InputSensitivity.steps()).is_equal(3)
	assert_int(InputSensitivity.normal()).is_equal(1)
	assert_str(InputSensitivity.label(0)).is_equal("둔감")
	assert_str(InputSensitivity.label(1)).is_equal("보통")
	assert_str(InputSensitivity.label(2)).is_equal("민감")
	assert_float(d.flick_scale[0]).is_equal_approx(1.25, 0.001)
	assert_float(d.flick_scale[1]).is_equal_approx(1.0, 0.001)
	assert_float(d.flick_scale[2]).is_equal_approx(0.8, 0.001)
	assert_float(d.hold_offset[0]).is_equal_approx(0.10, 0.001)
	assert_float(d.hold_offset[1]).is_equal_approx(0.0, 0.001)
	assert_float(d.hold_offset[2]).is_equal_approx(-0.10, 0.001)


## 처음 값은 보통 = 예전과 같은 판정 (곱 1, 더함 0).
func test_default_is_normal_and_unchanged() -> void:
	assert_int(GameSettings.dash_sense).is_equal(1)
	assert_int(GameSettings.charge_start).is_equal(1)
	assert_float(InputSensitivity.flick_scale()).is_equal(1.0)
	assert_float(InputSensitivity.hold_offset()).is_equal(0.0)
	assert_float(TouchMoveInput.new().flick_scale).is_equal(1.0)


func test_new_install_loads_normal() -> void:
	GameSettings.dash_sense = 2
	GameSettings.charge_start = 0
	var cfg := ConfigFile.new()
	cfg.set_value("game", "hero_id", "yi_sun_sin")  # 감도 칸이 없는 옛 저장
	cfg.save(GameSettings.settings_path)
	GameSettings.load_settings()
	assert_int(GameSettings.dash_sense).is_equal(1)
	assert_int(GameSettings.charge_start).is_equal(1)


func test_save_and_load() -> void:
	GameSettings.dash_sense = 0
	GameSettings.charge_start = 2
	assert_int(GameSettings.save_settings()).is_equal(OK)
	InputSensitivity.pin_normal()
	GameSettings.load_settings()
	assert_int(GameSettings.dash_sense).is_equal(0)
	assert_int(GameSettings.charge_start).is_equal(2)


## 설정 화면: 누를 때마다 보통 → 민감 → 둔감 → 보통, 바로 저장.
func test_settings_rows_cycle_and_save() -> void:
	var screen: SettingsScreen = auto_free(SettingsScreen.new())
	add_child(screen)
	screen.size = Vector2(720, 1280)
	screen.open()
	for row: StringName in [&"dash_sense", &"charge_start"]:
		var at := screen.row_rect(SettingsScreen.ROWS.find(row)).get_center()
		var seen: Array[String] = []
		for i in 3:
			screen.handle_touch(0, at, true)
			screen.handle_touch(0, at, false)
			seen.append(screen.cycle_word(row))
		assert_array(seen).is_equal(["민감", "둔감", "보통"])
	GameSettings.dash_sense = 2
	GameSettings.charge_start = 0
	GameSettings.load_settings()  # 화면이 누를 때마다 저장했다: 마지막 보통
	assert_int(GameSettings.dash_sense).is_equal(1)
	assert_int(GameSettings.charge_start).is_equal(1)
	screen.close()


## 열네 줄이 720×1280 판 안에, 닫기 단추 위에서 끝난다.
func test_rows_fit_portrait() -> void:
	var screen: SettingsScreen = auto_free(SettingsScreen.new())
	screen.size = Vector2(720, 1280)
	assert_float(screen.panel_rect().position.y).is_greater_equal(0.0)
	assert_float(screen.panel_rect().end.y).is_less_equal(1280.0)
	var last := SettingsScreen.ROWS.size() - 1
	assert_float(screen.row_rect(last).end.y).is_less_equal(screen.close_rect().position.y)


## 손가락 누름마다 TouchController가 지금 단계를 TouchMoveInput에 넣는다 (다시 켜지 않아도).
func test_dash_sense_reaches_touch_input_live() -> void:
	var ctrl: TouchController = auto_free(TouchController.new())
	GameSettings.dash_sense = 0
	ctrl.handle_event(_touch(0, Vector2(300, 600), true), 0.0)
	assert_float(ctrl.touch_input.flick_scale).is_equal_approx(1.25, 0.001)
	ctrl.handle_event(_touch(0, Vector2(300, 600), false), 0.2)
	GameSettings.dash_sense = 2
	ctrl.handle_event(_touch(0, Vector2(300, 600), true), 1.0)
	assert_float(ctrl.touch_input.flick_scale).is_equal_approx(0.8, 0.001)


## 멈춰 있다 튕김 (기준 70px·700px/s): 80px은 보통에서 내닫기, 둔감(87.5px)에선 아님. 62px은 보통에선 아님, 민감(56px)에선 내닫기.
func test_flick_scale_moves_the_thresholds() -> void:
	assert_bool(_rest_flick(80.0, 1.0)).is_true()
	assert_bool(_rest_flick(80.0, 1.25)).is_false()
	assert_bool(_rest_flick(62.0, 1.0)).is_false()
	assert_bool(_rest_flick(62.0, 0.8)).is_true()


## 기 모으기 시작: 영웅 값(0.35·연타 중 0.55)에 더한다 — 둔감 0.45·0.65, 민감 0.25·0.45. 영웅 값 자체는 그대로.
func test_charge_start_offsets_kit_values() -> void:
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.kit = SkillKit.new()
	var g := SkillGesture.new()
	var want := {0: [0.45, 0.65], 1: [0.35, 0.55], 2: [0.25, 0.45]}
	for step: int in want:
		GameSettings.charge_start = step
		g.last_tap = -INF
		assert_float(g.threshold(c, 10.0)).is_equal_approx(want[step][0], 0.001)
		g.last_tap = 9.9  # 연타 중
		assert_float(g.threshold(c, 10.0)).is_equal_approx(want[step][1], 0.001)
	assert_float(c.kit.gesture_hold_threshold).is_equal_approx(0.35, 0.001)
	assert_float(c.kit.gesture_mash_hold_threshold).is_equal_approx(0.55, 0.001)


## 봇·시뮬: 판 앞 reset_globals가 늘 보통으로 되돌린다.
func test_sims_are_pinned_to_normal() -> void:
	GameSettings.dash_sense = 0
	GameSettings.charge_start = 2
	BossSim.reset_globals()
	assert_int(GameSettings.dash_sense).is_equal(1)
	assert_int(GameSettings.charge_start).is_equal(1)
	assert_float(InputSensitivity.flick_scale()).is_equal(1.0)
	assert_float(InputSensitivity.hold_offset()).is_equal(0.0)


## 고정 중엔 설정 파일을 다시 읽어 단계가 바뀌어도 판정은 보통 (시험 훅이 묶음마다 켠다).
func test_pin_survives_settings_reload() -> void:
	GameSettings.dash_sense = 0
	GameSettings.charge_start = 2
	assert_int(GameSettings.save_settings()).is_equal(OK)
	InputSensitivity.pin_normal()
	GameSettings.load_settings()
	assert_int(GameSettings.dash_sense).is_equal(0)  # 저장 값은 그대로 읽힌다
	assert_float(InputSensitivity.flick_scale()).is_equal(1.0)
	assert_float(InputSensitivity.hold_offset()).is_equal(0.0)


func _rest_flick(dist: float, scale: float) -> bool:
	var input := TouchMoveInput.new()
	input.flick_scale = scale
	input.touch_down(0, Vector2(300, 600), 0.0)
	var dir := input.touch_move(0, Vector2(300, 600 - dist), 1.0)  # 1초 쉰 뒤 한 번에 (100ms 창 = dist × 10 px/s)
	return dir != Vector2.ZERO


func _touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e
