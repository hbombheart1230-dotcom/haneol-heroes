extends GdUnitTestSuite
## 봇 23 귀 (BotHear): 게임이 버린 소리는 못 듣는다. 끄면 앞 봇 그대로.

var _on: bool
var _probe: Callable


func before_test() -> void:
	_on = BotHear.ON
	_probe = FeedbackAudio.probe
	BotHear.ON = false
	BotHear.reset()


func after_test() -> void:
	BotHear.ON = false
	BotHear.reset()
	BotHear.ON = _on
	FeedbackAudio.probe = _probe


func test_a_sound_too_close_to_the_last_one_is_not_heard() -> void:
	BotHear.asked(&"e_windup", 0.06, 1.0)
	BotHear.asked(&"e_windup", 0.06, 1.03)  # 게임이 버린다
	BotHear.asked(&"slam", 0.06, 1.03)  # 다른 소리는 난다
	assert_int(int(BotHear.c["cut"])).is_equal(1)
	assert_bool(BotHear.claim(&"e_windup", 1.03)).is_true()
	assert_bool(BotHear.claim(&"e_windup", 1.03)).is_false()  # 한 소리에 예고 하나
	assert_bool(BotHear.claim(&"slam", 1.03)).is_true()
	BotHear.asked(&"e_windup", 0.06, 1.1)
	assert_bool(BotHear.claim(&"e_windup", 1.1)).is_true()


func test_an_old_sound_does_not_belong_to_a_new_tell() -> void:
	BotHear.asked(&"e_windup", 0.06, 1.0)
	assert_bool(BotHear.claim(&"e_windup", 1.2)).is_false()


func test_crowd_and_hard_gaps_follow_the_game() -> void:
	var b := SoundBank.new()
	b.crowd = [&"step"]
	b.crowd_gap = Vector2(0.08, 0.12)
	b.hard_gap = {&"drum": 0.2}
	assert_float(BotHear.gap_of(b, &"step", 0.06, false)).is_equal_approx(0.1, 0.001)
	assert_float(BotHear.gap_of(b, &"step", 0.06, true)).is_equal(0.06)
	assert_float(BotHear.gap_of(b, &"drum", 0.06, false)).is_equal(0.2)
	assert_float(BotHear.gap_of(null, &"drum", 0.06, false)).is_equal(0.06)


func test_off_hears_everything_and_on_needs_the_sound() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	assert_bool(BotHear.heard(a)).is_true()
	BotHear.ON = true
	assert_bool(BotHear.heard(a)).is_false()


func test_probe_is_taken_only_when_on() -> void:
	FeedbackAudio.probe = Callable()
	BotHear.reset()
	assert_bool(FeedbackAudio.probe.is_valid()).is_false()
	BotHear.ON = true
	BotHear.reset()
	assert_bool(FeedbackAudio.probe.is_valid()).is_true()
