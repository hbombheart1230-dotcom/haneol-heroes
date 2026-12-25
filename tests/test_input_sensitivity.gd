extends GdUnitTestSuite
## 설정 "내닫기 감도"·"기 모으기 시작" (사용자 12-16): 다섯 단계를 나란한 다섯 단추로 (다섯째 가장 민감은 사용자 12-25).
## 보통 = 지금까지의 값, 값은 data/input/sensitivity.tres, 저장·읽기, 설정 화면에서 고르기, 튕김 기준·모으기 시작에 바로 먹음, 시뮬은 늘 보통.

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


func test_data_matches_the_five_steps() -> void:
	var d := InputSensitivity.DATA
	assert_int(InputSensitivity.steps()).is_equal(5)
	assert_int(InputSensitivity.normal()).is_equal(1)
	assert_str(InputSensitivity.label(0)).is_equal("둔감")
	assert_str(InputSensitivity.label(1)).is_equal("보통")
	assert_str(InputSensitivity.label(2)).is_equal("민감")
	assert_str(InputSensitivity.label(3)).is_equal("아주 민감")
	assert_str(InputSensitivity.label(4)).is_equal("가장 민감")
	assert_float(d.flick_scale[0]).is_equal_approx(1.25, 0.001)
	assert_float(d.flick_scale[1]).is_equal_approx(1.0, 0.001)
	assert_float(d.flick_scale[2]).is_equal_approx(0.8, 0.001)
	assert_float(d.flick_scale[3]).is_equal_approx(0.65, 0.001)
	for i in 4:
		assert_float(d.move_scale[i]).is_equal_approx([1.25, 1.0, 0.8, 0.8][i], 0.001)
	assert_float(d.hold_offset[0]).is_equal_approx(0.10, 0.001)
	assert_float(d.hold_offset[1]).is_equal_approx(0.0, 0.001)
	assert_float(d.hold_offset[2]).is_equal_approx(-0.10, 0.001)
	assert_float(d.hold_offset[3]).is_equal_approx(-0.17, 0.001)
	assert_float(d.rest_rise[3]).is_equal_approx(13000.0, 0.1)
	assert_float(d.regrip_rise[3]).is_equal_approx(13000.0, 0.1)
	# 다섯째: 넷째와 같되 천천히 밀기 문턱 10000, 모으기는 한 걸음 더 짧게 (바닥 0.12)
	assert_float(d.flick_scale[4]).is_equal_approx(d.flick_scale[3], 0.001)
	assert_float(d.move_scale[4]).is_equal_approx(d.move_scale[3], 0.001)
	assert_float(d.rest_rise[4]).is_equal_approx(10000.0, 0.1)
	assert_float(d.regrip_rise[4]).is_equal_approx(d.regrip_rise[3], 0.1)
	assert_float(d.hold_offset[4]).is_equal_approx(-0.22, 0.001)
	assert_float(d.hold_floor[4]).is_equal_approx(0.12, 0.001)
	for i in 4:
		assert_float(d.hold_floor[i]).is_equal_approx(0.05, 0.001)
	for arr: PackedFloat32Array in [d.flick_scale, d.move_scale, d.rest_rise, d.regrip_rise, d.hold_offset, d.hold_floor]:
		assert_int(arr.size()).is_equal(InputSensitivity.steps())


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
	cfg.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "stage_records", {})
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


## 옛 저장(0~3)은 그대로 1~4번 단추: 읽어도 다른 단계로 바뀌지 않는다. 다섯째(4)도 저장·읽기.
func test_old_saves_keep_their_step() -> void:
	for step in 5:
		var cfg := ConfigFile.new()
		cfg.set_value("game", "cleared_stages", PackedStringArray())
		cfg.set_value("game", "hero_clears", {})
		cfg.set_value("game", "stage_records", {})
		cfg.set_value("controls", "dash_sense", step)
		cfg.set_value("controls", "charge_start", step)
		cfg.save(GameSettings.settings_path)
		GameSettings.load_settings()
		assert_int(GameSettings.dash_sense).is_equal(step)
		assert_int(GameSettings.charge_start).is_equal(step)


## 설정 화면: 다섯 단추를 한 번 누르면 바로 그 단계, 바로 저장. 줄의 단추 밖은 아무 일 없음.
func test_settings_buttons_pick_and_save() -> void:
	var screen: SettingsScreen = auto_free(SettingsScreen.new())
	add_child(screen)
	screen.size = Vector2(720, 1280)
	screen.open()
	for row: StringName in [&"dash_sense", &"charge_start"]:
		for k: int in [4, 0, 3, 2, 1, 4]:
			_press(screen, screen.sense_rect(row, k).get_center())
			assert_int(int(screen.value_of(row))).is_equal(k)
		var r := screen.row_rect(SettingsScreen.ROWS.find(row))
		_press(screen, Vector2(r.position.x + 30.0, r.position.y + 20.0))  # 줄 이름
		assert_int(int(screen.value_of(row))).is_equal(4)
	GameSettings.dash_sense = 0
	GameSettings.charge_start = 0
	GameSettings.load_settings()  # 화면이 누를 때마다 저장했다
	assert_int(GameSettings.dash_sense).is_equal(4)
	assert_int(GameSettings.charge_start).is_equal(4)
	screen.close()


## 모든 줄이 판 안에(720×1280, 긴 폰 720×1600, 폴드 안쪽처럼 넓은 1420×1280), 닫기 단추 위에서 끝난다. 다섯 단추는 96 이상, 줄 안.
func test_rows_fit_screens() -> void:
	for size: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(1420, 1280)]:
		var screen: SettingsScreen = auto_free(SettingsScreen.new())
		screen.size = size
		assert_float(screen.panel_rect().position.y).is_greater_equal(0.0)
		assert_float(screen.panel_rect().end.y).is_less_equal(size.y)
		var last := SettingsScreen.ROWS.size() - 1
		assert_float(screen.row_rect(last).end.y).is_less_equal(screen.close_rect().position.y)
		for i in last:
			assert_float(screen.row_rect(i).end.y).is_less_equal(screen.row_rect(i + 1).position.y)
		for row: StringName in SettingsScreen.SENSE_ROWS:
			var r := screen.row_rect(SettingsScreen.ROWS.find(row))
			for k in 5:
				var b := screen.sense_rect(row, k)
				assert_float(b.size.x).is_greater_equal(96.0)
				assert_float(b.size.y).is_greater_equal(96.0)
				assert_bool(r.encloses(b)).override_failure_message("%s %d %s %s" % [row, k, r, b]).is_true()
				if k > 0:
					assert_bool(b.intersects(screen.sense_rect(row, k - 1))).is_false()


## 다섯째의 천천히 밀기 문턱 10000: 같은 빨라짐(가속)으로 밀 때, 넷째는 "밀기"로 거르고 다섯째는 내닫는 구간이 있다.
## 넷째만 내닫고 다섯째는 아닌 빠르기는 없다.
func test_fifth_step_catches_softer_flicks() -> void:
	var only_fifth := 0
	for a in range(8000, 20001, 250):
		var fourth := _accel_dash(3, float(a))
		var fifth := _accel_dash(4, float(a))
		assert_bool(fourth and not fifth).is_false()
		only_fifth += 1 if fifth and not fourth else 0
	assert_int(only_fifth).is_greater(0)


func _accel_dash(step: int, accel: float) -> bool:
	GameSettings.dash_sense = step
	var input := TouchMoveInput.new()
	InputSensitivity.apply(input)
	input.touch_down(0, Vector2(100, 640), 0.0)
	var dashed := false
	for i in range(1, 10):
		var t := i / 60.0
		var at := Vector2(100.0 + accel * t * t * 0.5, 640)
		dashed = input.touch_move(0, at, 1.0 + t) != Vector2.ZERO or dashed  # 1초 쉰 뒤 밀기 시작
	return dashed


func _press(screen: SettingsScreen, at: Vector2) -> void:
	screen.handle_touch(0, at, true)
	screen.handle_touch(0, at, false)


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
	assert_float(ctrl.touch_input.move_flick_scale).is_equal_approx(0.8, 0.001)
	ctrl.handle_event(_touch(0, Vector2(300, 600), false), 1.2)
	GameSettings.dash_sense = 3
	ctrl.handle_event(_touch(0, Vector2(300, 600), true), 2.0)
	assert_float(ctrl.touch_input.flick_scale).is_equal_approx(0.65, 0.001)
	assert_float(ctrl.touch_input.move_flick_scale).is_equal_approx(0.8, 0.001)
	assert_float(ctrl.touch_input.rest_rise).is_equal_approx(13000.0, 0.1)
	ctrl.handle_event(_touch(0, Vector2(300, 600), false), 2.2)
	GameSettings.dash_sense = 4
	ctrl.handle_event(_touch(0, Vector2(300, 600), true), 3.0)
	assert_float(ctrl.touch_input.rest_rise).is_equal_approx(10000.0, 0.1)
	assert_float(ctrl.touch_input.regrip_rise).is_equal_approx(13000.0, 0.1)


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
	var want := {0: [0.45, 0.65], 1: [0.35, 0.55], 2: [0.25, 0.45], 3: [0.18, 0.38], 4: [0.13, 0.33]}
	for step: int in want:
		GameSettings.charge_start = step
		g.last_tap = -INF
		assert_float(g.threshold(c, 10.0)).is_equal_approx(want[step][0], 0.001)
		g.last_tap = 9.9  # 연타 중
		assert_float(g.threshold(c, 10.0)).is_equal_approx(want[step][1], 0.001)
	# 가장 민감의 바닥: 영웅 값이 더 짧아져도 0.12 아래로는 안 내려간다 (탭이 모으기로 새지 않게)
	GameSettings.charge_start = 4
	g.last_tap = -INF
	c.kit.gesture_hold_threshold = 0.2
	assert_float(g.threshold(c, 10.0)).is_equal_approx(0.12, 0.001)
	c.kit.gesture_hold_threshold = 0.35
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
	assert_float(InputSensitivity.move_flick_scale()).is_equal(1.0)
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


## 아주 민감 (멈춤 ×0.65, 그 밖 ×0.8): 멈췄다 짧게 튕기기(100ms에 50px)는 대시, 민감에서는 아님.
## 걷다가 빨라지기(400 → 1150px/s)는 민감과 같이 대시 아님 (모든 기준을 ×0.65로 낮추면 대시가 된다).
func test_very_high_lowers_rest_only() -> void:
	assert_bool(_rest_flick(50.0, 0.65)).is_true()
	assert_bool(_rest_flick(50.0, 0.8)).is_false()
	assert_bool(_walk_then_speed_up(0.65, 0.8)).is_false()
	assert_bool(_walk_then_speed_up(0.8, 0.8)).is_false()
	assert_bool(_walk_then_speed_up(0.65, 0.65)).is_true()  # 이동 중 기준까지 낮추면 새는 것 (그래서 따로 둔다)


## 아주 민감에서도 걷다 꺾기·빠르게 걷기·손 떼기는 대시가 아니다 (test_touch_move_flick의 걷기 경우를 같은 값으로).
func test_very_high_walking_does_not_dash() -> void:
	for leg: Array in [[Vector2.RIGHT, 1000.0, Vector2.RIGHT], [Vector2.DOWN, 1600.0, Vector2.DOWN], [Vector2.RIGHT, 1500.0, Vector2.UP], [Vector2.RIGHT, 700.0, Vector2.LEFT]]:
		var input := _very_high()
		input.touch_down(0, Vector2(360, 640), 0.0)
		var t := 0.0
		var pos := Vector2(360, 640)
		var flicks := 0
		for i in 50:
			t += 1.0 / 60.0
			pos += (leg[0] if i < 30 else leg[2]) * float(leg[1]) / 60.0
			if input.touch_move(0, pos, t) != Vector2.ZERO and t > 0.25:
				flicks += 1
		if input.touch_up(0, pos + leg[2] * 16.0, t + 1.0 / 60.0) != Vector2.ZERO:
			flicks += 1
		assert_int(flicks).override_failure_message("걷기 %s" % [leg]).is_equal(0)


func _very_high() -> TouchMoveInput:
	var input := TouchMoveInput.new()
	input.flick_scale = InputSensitivity.DATA.flick_scale[3]
	input.move_flick_scale = InputSensitivity.DATA.move_scale[3]
	return input


## 0.5초 동안 400px/s로 걷다가 1150px/s로 빨라진다 (60Hz). 대시가 나오면 true.
func _walk_then_speed_up(rest: float, move: float) -> bool:
	var input := TouchMoveInput.new()
	input.flick_scale = rest
	input.move_flick_scale = move
	input.touch_down(0, Vector2(100, 640), 0.0)
	var t := 0.0
	var pos := Vector2(100, 640)
	var dashed := false
	for i in 42:
		t += 1.0 / 60.0
		pos += Vector2.RIGHT * (400.0 if i < 30 else 1150.0) / 60.0
		dashed = input.touch_move(0, pos, t) != Vector2.ZERO or dashed
	return dashed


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
