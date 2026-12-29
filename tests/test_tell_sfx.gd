extends GdUnitTestSuite
## 예고 소리 (사용자 37 "예고 소리 빼"): 지옥에서 진짜 적이 예고를 열어도 소리·떼 소리 낮춤·심장 비킴이 없고, 치는 소리는 그대로.
## 영웅이 맞을 때 몸 번쩍임은 흰색 (빨강은 적 예고 전용).

const BANK := preload("res://data/audio/sfx_bank.tres")

var heard: Array = []
var fb: Feedback


func before_test() -> void:
	heard = []
	fb = auto_free(Feedback.new())
	fb.bank = BANK
	add_child(fb)
	SfxFocus.reset()
	FeedbackAudio.probe = func(kind: StringName, _gap: float, _pitch: float, _db: float, _key: bool) -> void: heard.append(kind)


func after_test() -> void:
	FeedbackAudio.probe = Callable()
	SfxFocus.reset()


func _enemy(id: String, level: int) -> Enemy:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(e)
	e.set_physics_process(false)
	e.attack.tell_level = level
	return e


func test_hell_windup_is_silent_and_leaves_the_mix_alone() -> void:
	for id in ["waegun_soldier", "waegun_captain", "waegun_elite", "waegun_commander"]:
		for level in 3:
			var e := _enemy(id, level)
			e.attack.data = e.attack.data.duplicate()
			e.attack.data.windup_sfx = &""
			heard = []
			SfxFocus.reset()
			TellSound.play(e, EnemyActions.windup_sound(e.attack.data, level))
			EnemyActions.play_windup(e.attack)
			if level < 2:
				assert_array(heard).override_failure_message("%s %d" % [id, level]).is_equal([&"e_windup", &"e_windup"])
				continue
			assert_array(heard).override_failure_message(id).is_empty()
			assert_bool(SfxFocus.speaking()).override_failure_message(id).is_false()
			TellSound.strike(e, e.attack.data)
			assert_array(heard).override_failure_message(id).is_equal([EnemyActions.sfx_for(e.attack.data, false)])


func test_hell_record_says_no_sound() -> void:
	var e := _enemy("waegun_captain", 2)
	assert_int(HitRecord.sfx_code(e.attack)).is_equal(0)
	e.attack.tell_level = 0
	assert_int(HitRecord.sfx_code(e.attack)).is_equal(2)


## 예고 말고 다른 순간(갈고리 던짐·해일·아군 장면)에 남은 tell_* 소리: 짧고, 저음 한 음만 울리지 않는다 ("부욱 이상한 소리" = 미끄러지던 합성음).
## 부호가 바뀌는 횟수로 본다 (100Hz 한 음이면 초당 200번, 녹음된 천·나무·돌은 훨씬 잦다).
func test_kept_tell_sounds_are_short_and_not_a_single_low_tone() -> void:
	for kind: StringName in [&"tell_slam", &"tell_shockwave", &"tell_charge", &"tell_pull"]:
		assert_bool(BANK.has(kind)).override_failure_message(String(kind)).is_true()
		for s: AudioStreamWAV in BANK.variants(kind):
			assert_float(s.get_length()).override_failure_message(String(kind)).is_less_equal(0.351)
			var pcm := s.data
			var flips := 0
			for i in range(2, pcm.size() - 1, 2):
				if (pcm.decode_s16(i) < 0) != (pcm.decode_s16(i - 2) < 0):
					flips += 1
			assert_float(flips / s.get_length()).override_failure_message(String(kind)).is_greater(1000.0)


func test_hero_flash_is_white() -> void:
	var c := Feedback.feel_data().reaction_data().hero_flash_color
	assert_bool(absf(c.r - c.g) < 0.05 and absf(c.g - c.b) < 0.05 and c.r >= 1.0).override_failure_message(str(c)).is_true()
