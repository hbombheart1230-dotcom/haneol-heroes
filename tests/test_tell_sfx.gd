extends GdUnitTestSuite
## 새 예고 소리 7개 (2026-12-02 사용자 OK): 종류마다 다른 소리, 묶음에 있고, 북잡이·영웅이 쓰는 소리와 겹치지 않음.
## 영웅이 맞을 때 몸 번쩍임은 흰색 (빨강은 적 예고 전용).

const OLD := [&"gugak_buk", &"gugak_jing", &"gugak_pyeon", &"w_spear", &"e_heavy", &"e_bow", &"e_swing"]


func test_tell_sounds_are_new_distinct_and_loaded() -> void:
	var d := TellShowData.get_default()
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	var seen := {}
	for k in EnemyAttackData.Kind.values():
		var s := StringName(d.kind_sfx.get(int(k), &""))
		assert_bool(s != &"").override_failure_message("kind %d" % k).is_true()
		assert_bool(bank.has(s)).override_failure_message(String(s)).is_true()
		assert_bool(OLD.has(s)).override_failure_message("%s overlaps" % s).is_false()
		assert_bool(seen.has(s)).override_failure_message("%s twice" % s).is_false()
		seen[s] = true


func test_hero_flash_is_white() -> void:
	var c := Feedback.feel_data().reaction_data().hero_flash_color
	assert_bool(absf(c.r - c.g) < 0.05 and absf(c.g - c.b) < 0.05 and c.r >= 1.0).override_failure_message(str(c)).is_true()


## 예고 소리는 짧고, 한 음만 울리지 않는다 (사용자 37 "부욱 이상한 소리" = 저음 한 음이 미끄러지던 합성음).
## 잡음 몫: 옆 표본끼리 부호가 바뀌는 횟수로 본다 (100Hz 한 음이면 초당 200번, 녹음된 천·나무·갑옷은 그보다 훨씬 잦다).
func test_tell_sounds_are_short_and_not_a_single_low_tone() -> void:
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	for kind: StringName in TellShowData.get_default().kind_sfx.values():
		for s: AudioStreamWAV in bank.variants(kind):
			assert_float(s.get_length()).override_failure_message(String(kind)).is_less_equal(0.351)
			var pcm := s.data
			var n := pcm.size() / 2
			var flips := 0
			for i in range(1, n):
				if (pcm.decode_s16(i * 2) < 0) != (pcm.decode_s16(i * 2 - 2) < 0):
					flips += 1
			assert_float(flips / s.get_length()).override_failure_message(String(kind)).is_greater(1000.0)
