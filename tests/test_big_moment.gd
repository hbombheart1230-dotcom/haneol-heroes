extends GdUnitTestSuite
## 큰 순간 소리·진동 시험판 (BigMoment, 12-17): 자료 모양·바꿈(replace)·꺼짐.


func test_every_moment_sound_exists_in_bank() -> void:
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	var d := BigMomentData.get_default()
	assert_bool(d.on).is_true()
	for id in d.moments:
		for s: Array in (d.moments[id] as Dictionary).get("snd", []):
			assert_bool(bank.sounds.has(StringName(s[0]))).override_failure_message("%s: %s" % [id, s[0]]).is_true()


func test_replace_moments_skip_old_sound_and_off_restores() -> void:
	var d := BigMomentData.get_default()
	assert_bool(BigMoment.fire(&"phase")).is_true()  # 국면: 예전 북 대신
	assert_bool(BigMoment.fire(&"frenzy")).is_false()  # 광폭: 예전 포효 위에 진동만 더함
	assert_bool(BigMoment.fire(&"nope")).is_false()
	d.on = false
	assert_bool(BigMoment.fire(&"phase")).is_false()  # 끄면 예전 소리 그대로
	assert_vector(BigMoment.pulse(&"dash")).is_equal(Vector2.ZERO)
	d.on = true
	assert_float(BigMoment.pulse(&"dash").x).is_greater(0.0)


func test_basic_hit_default_mode_is_as_now() -> void:
	assert_int(BigMomentData.get_default().basic_hit_mode).is_equal(0)
	assert_float(BigMomentData.get_default().quiet_after).is_equal(0.25)
