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


func test_stop_shake_shrinks_and_alternates() -> void:
	assert_float(StopShake.offset_at(0, 160, 4.0, 0)).is_equal(4.0)
	assert_float(StopShake.offset_at(0, 160, 4.0, 1)).is_equal(-4.0)
	assert_float(StopShake.offset_at(80, 160, 4.0, 0)).is_equal(2.0)
	assert_float(StopShake.offset_at(160, 160, 4.0, 0)).is_equal(0.0)


func test_fight_flags_follow_switch() -> void:
	var d := BigMomentData.get_default()
	for f in [&"keep_merged_stops", &"kalbaram_release", &"soft_finisher_bite"]:
		assert_bool(d.flag(f)).override_failure_message(f).is_true()
	d.on = false
	for f in [&"keep_merged_stops", &"kalbaram_release", &"soft_finisher_bite"]:
		assert_bool(d.flag(f)).override_failure_message(f).is_false()
	d.on = true


func test_keep_merged_keeps_short_stop_after_stop() -> void:
	GameTime.reset_all()
	GameTime.merge_gap_ms = 250
	GameTime.merge_keep_s = 0.2
	GameTime._last_end_ms = GameTime.now_ms()
	GameTime.keep_merged = true
	GameTime.tracing = true
	GameTime.stop(Engine.get_main_loop() as SceneTree, 0.05)
	var kept: bool = not bool(GameTime.trace.back()[4])
	GameTime.reset_all()
	Engine.time_scale = 1.0
	assert_bool(kept).is_true()


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
