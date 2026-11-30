extends GdUnitTestSuite
## 진동 무늬 (feel_program ④): 짧은 진동을 이어 붙인 무늬를 데이터로, 상황마다 후보 2개(가·나),
## 설정 "진동 무늬 (시험)"으로 지금 그대로·가·나를 고른다. 진동 끄기는 그대로 따른다.

const CUES: Array[StringName] = [&"kill", &"counter", &"dash", &"finisher", &"skill", &"hurt"]
## 지금(0)에서 예전에 진동이 없던 상황 (새로 생긴 자리).
const NEW_CUES: Array[StringName] = [&"kill", &"counter", &"dash"]

var _was_on := true
var _was_choice := 0
var screen: SettingsScreen


func before_test() -> void:
	_was_on = GameSettings.haptics_enabled
	_was_choice = GameSettings.haptic_pattern
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.haptics_enabled = true
	Haptics.last = []


func after_test() -> void:
	GameSettings.haptics_enabled = _was_on
	GameSettings.haptic_pattern = _was_choice
	get_tree().paused = false
	Feedback.instance = null


func _feedback() -> Feedback:
	var f: Feedback = auto_free(Feedback.new())
	f.sfx_enabled = false
	add_child(f)
	return f


func test_every_cue_has_two_short_valid_patterns() -> void:
	var book := HapticPlayer.book()
	for id in CUES:
		var c := book.cue(id)
		assert_object(c).override_failure_message("상황 %s 없음" % id).is_not_null()
		assert_object(c.choice_a).is_not_null()
		assert_object(c.choice_b).is_not_null()
		assert_bool(c.choice_a.label != c.choice_b.label).is_true()
		for p: HapticPattern in [c.choice_a, c.choice_b]:
			assert_int(p.amp.size()).is_equal(p.ms.size())
			assert_int(p.gap_ms.size()).is_equal(p.ms.size() - 1)
			assert_int(p.steps().size()).is_equal(p.ms.size())
			assert_float(p.length()).override_failure_message("%s %s 너무 김" % [id, p.label]).is_less_equal(0.25)
			for i in p.ms.size():
				assert_int(p.ms[i]).is_between(1, 80)
				assert_float(p.amp[i]).is_between(0.05, 1.0)
				if i > 0:
					assert_int(p.gap_ms[i - 1]).is_greater_equal(p.ms[i - 1])  # 앞 진동이 끝난 뒤 다음 진동 (겹치면 끊긴다)


func test_steps_time_from_gaps() -> void:
	var p := HapticPattern.new()
	p.ms = PackedInt32Array([18, 18, 10])
	p.amp = PackedFloat32Array([0.45, 0.3, 2.0])
	p.gap_ms = PackedInt32Array([70, 40])
	var s := p.steps()
	assert_int(s.size()).is_equal(3)
	assert_float(float(s[1][0])).is_equal_approx(0.07, 0.0001)
	assert_float(float(s[2][0])).is_equal_approx(0.11, 0.0001)
	assert_float(float(s[2][2])).is_equal(1.0)  # 세기는 0~1로
	assert_float(p.length()).is_equal_approx(0.12, 0.0001)


func test_choice_zero_keeps_old_behaviour() -> void:
	GameSettings.haptic_pattern = 0
	for id in CUES:
		assert_object(HapticPlayer.chosen(id)).is_null()
	var fb := _feedback()
	for id in NEW_CUES:
		assert_bool(HapticPlayer.cue(fb, id)).is_false()  # 예전에 없던 자리는 그대로 없음
	assert_array(Haptics.last).is_empty()
	assert_bool(HapticPlayer.cue(fb, &"hurt", 40, 0.6)).is_true()  # 예전 한 번짜리
	assert_array(Haptics.last).is_equal([40, 0.6])


func test_choices_pick_a_and_b() -> void:
	var c := HapticPlayer.book().cue(&"kill")
	GameSettings.haptic_pattern = 1
	assert_object(HapticPlayer.chosen(&"kill")).is_same(c.choice_a)
	GameSettings.haptic_pattern = 2
	assert_object(HapticPlayer.chosen(&"kill")).is_same(c.choice_b)
	var fb := _feedback()
	assert_bool(HapticPlayer.cue(fb, &"kill", 99, 1.0)).is_true()
	var first: Array = c.choice_b.steps()[0]
	assert_array(Haptics.last).is_equal([first[1], first[2]])  # 무늬의 첫 진동 (예전 값이 아니라)


func test_haptics_off_silences_patterns() -> void:
	GameSettings.haptics_enabled = false
	GameSettings.haptic_pattern = 1
	var fb := _feedback()
	for id in CUES:
		assert_bool(HapticPlayer.cue(fb, id, 40, 0.6)).is_false()
	assert_bool(HapticPlayer.play(null, HapticPlayer.chosen(&"counter"))).is_false()
	assert_array(Haptics.last).is_empty()


func test_rest_of_pattern_follows_in_real_time() -> void:
	GameSettings.haptic_pattern = 1
	var p := HapticPlayer.chosen(&"finisher")
	assert_int(p.steps().size()).is_greater(1)
	assert_bool(HapticPlayer.play(null, p)).is_true()
	Engine.time_scale = 0.05  # 멈춤·느려짐 중에도 실제 시간으로
	await get_tree().create_timer(p.length() + 0.1, true, false, true).timeout
	Engine.time_scale = 1.0
	var last: Array = p.steps()[-1]
	assert_array(Haptics.last).is_equal([last[1], last[2]])


func test_settings_row_cycles_and_persists() -> void:
	screen = auto_free(SettingsScreen.new())
	screen.size = Vector2(720, 1280)
	add_child(screen)
	screen.open()
	GameSettings.haptic_pattern = 0
	var at := screen.row_rect(SettingsScreen.ROWS.find(&"haptic_pattern")).get_center()
	for want in [1, 2, 0, 1]:
		screen.handle_touch(0, at, true)
		screen.handle_touch(0, at, false)
		assert_int(GameSettings.haptic_pattern).is_equal(want)
	GameSettings.haptic_pattern = 0
	GameSettings.load_settings()
	assert_int(GameSettings.haptic_pattern).is_equal(1)
	assert_float(screen.row_rect(SettingsScreen.ROWS.size() - 1).end.y).is_less_equal(screen.close_rect().position.y)
	assert_bool(Rect2(Vector2.ZERO, screen.size).encloses(screen.panel_rect())).is_true()
