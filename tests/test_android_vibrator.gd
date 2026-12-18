extends GdUnitTestSuite
## AndroidVibrator: 미디어 쓰임 진동 (12-18 끊김·진동). PC에선 늘 false → Haptics가 엔진 진동으로.


func test_amplitude_matches_engine_bytes() -> void:
	assert_int(AndroidVibrator.amplitude_byte(0.5)).is_equal(127)
	assert_int(AndroidVibrator.amplitude_byte(1.0)).is_equal(255)
	assert_int(AndroidVibrator.amplitude_byte(2.0)).is_equal(255)
	assert_int(AndroidVibrator.amplitude_byte(0.001)).is_equal(1)
	assert_int(AndroidVibrator.amplitude_byte(0.0)).is_equal(-1)


func test_major_version_parses_android_release() -> void:
	assert_int(AndroidVibrator.major_version("13")).is_equal(13)
	assert_int(AndroidVibrator.major_version("16.0")).is_equal(16)
	assert_int(AndroidVibrator.major_version("12.1.0")).is_equal(12)
	assert_int(AndroidVibrator.major_version("")).is_equal(0)
	assert_int(AndroidVibrator.major_version("Windows 11")).is_equal(0)


func test_off_android_falls_back_to_engine() -> void:
	assert_bool(AndroidVibrator.pulse(30, 0.5)).is_false()
	var was := GameSettings.haptics_enabled
	GameSettings.haptics_enabled = true
	assert_bool(Haptics.pulse(30, 0.5)).is_true()  # 엔진 진동으로 그대로 낸다
	assert_array(Haptics.last).is_equal([30, 0.5])
	GameSettings.haptics_enabled = was
