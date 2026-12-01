extends GdUnitTestSuite
## 전장 굽기 모양 (BakeGrade): 작업 json의 "grade"가 묶음 값을 깔고 작업 값이 덮는지, 밝기 맞추기·검사 값.


func test_myeongnyang_grade_loads_with_red_mute() -> void:
	var g := BakeGrade.load_grade("myeongnyang")
	assert_bool(g.has("light") and g.has("recolor") and g.has("ink")).is_true()
	assert_float(float(g["recolor"]["red_mute"])).is_greater(0.0)
	assert_float(float(g["target_value"])).is_between(BakeGrade.VALUE_MIN, BakeGrade.VALUE_MAX)


func test_job_without_grade_is_unchanged() -> void:
	var job := {"name": "x", "light": {"key": 1.0}}
	assert_dict(BakeGrade.resolve(job)).is_equal(job)


func test_grade_is_base_and_job_values_win() -> void:
	var grade := {"light": {"key": 1.1, "rim": 0.7}, "recolor": {"mix": 0.35, "red_mute": 0.85},
		"ink": {"line_px": 1.8}, "target_value": 0.46}
	var job := {"name": "x", "light": {"key": 1.4}, "ink": {"grain": 0.1}}
	var out := BakeGrade.apply(job, grade)
	assert_float(float(out["light"]["key"])).is_equal(1.4)
	assert_float(float(out["light"]["rim"])).is_equal(0.7)
	assert_float(float(out["recolor"]["red_mute"])).is_equal(0.85)
	assert_float(float(out["ink"]["line_px"])).is_equal(1.8)
	assert_float(float(out["ink"]["grain"])).is_equal(0.1)
	assert_str(out["style"]).is_equal("ink")
	assert_float(float(out["target_value"])).is_equal(0.46)
	assert_bool(job.has("recolor")).override_failure_message("원래 작업은 그대로").is_false()


func test_job_style_and_target_are_kept() -> void:
	var out := BakeGrade.apply({"style": "plain", "target_value": 0.44}, {"ink": {}, "target_value": 0.46})
	assert_str(out["style"]).is_equal("plain")
	assert_float(float(out["target_value"])).is_equal(0.44)


func test_exposure_k_is_clamped() -> void:
	assert_float(BakeGrade.exposure_k(0.46, 0.23)).is_equal_approx(2.0, 0.001)
	assert_float(BakeGrade.exposure_k(0.46, 0.05)).is_equal(BakeGrade.K_MAX)
	assert_float(BakeGrade.exposure_k(0.46, 1.0)).is_equal(BakeGrade.K_MIN)
	assert_float(BakeGrade.exposure_k(0.46, 0.0)).is_equal(1.0)


func test_stats_and_problems() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.set_pixel(0, 0, Color(0.9, 0.1, 0.1))  # 빨강
	img.set_pixel(2, 0, Color(0.46, 0.46, 0.46))  # 회색
	var st := BakeGrade.stats(img)
	assert_int(st["pixels"]).is_equal(2)
	assert_float(st["red"]).is_equal_approx(0.5, 0.001)
	var bad := BakeGrade.problems(st)
	assert_bool(bad.size() >= 2).override_failure_message(str(bad)).is_true()  # 채도·빨강
	assert_int(BakeGrade.problems({"value": 0.46, "sat": 0.2, "red": 0.0}).size()).is_equal(0)
