extends GdUnitTestSuite
## 타격 멈춤 예산 (StopBudget · 스위치 '타격 멈춤', 12-18 떼 장면 끊김).

var _t := 0
var _mode := 0


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)
	_mode = StopBudgetData.get_default().mode
	_t = 10000
	GameTime.reset_all()
	GameTime.clock = func() -> int: return _t


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	StopBudgetData.get_default().mode = _mode
	GameTime.reset_all()
	GameTime.clock = Callable()


func _d() -> StopBudgetData:
	var d := StopBudgetData.new()
	d.budget_s = 0.25
	d.window_s = 1.0
	d.min_slice_s = 0.02
	return d


func test_allow_counts_only_new_slow_time() -> void:
	StopBudget.reset()
	var d := _d()
	assert_float(StopBudget.allow(0, 0.1, 0, d)).is_equal_approx(0.1, 0.001)
	assert_float(StopBudget.allow(50, 0.04, 100, d)).is_equal_approx(0.04, 0.001)  # 걸린 멈춤 안쪽: 공짜
	assert_float(StopBudget.used(50, 1.0)).is_equal_approx(0.1, 0.001)
	assert_float(StopBudget.allow(50, 0.1, 100, d)).is_equal_approx(0.1, 0.001)  # 0.05초 늘림만 셈
	assert_float(StopBudget.used(50, 1.0)).is_equal_approx(0.15, 0.001)


func test_allow_clips_then_refuses_then_refills() -> void:
	StopBudget.reset()
	var d := _d()
	assert_float(StopBudget.allow(0, 0.2, 0, d)).is_equal_approx(0.2, 0.001)
	assert_float(StopBudget.allow(300, 0.2, 0, d)).is_equal_approx(0.05, 0.001)  # 남은 0.05만
	assert_float(StopBudget.allow(400, 0.1, 0, d)).is_equal(0.0)  # 다 씀
	assert_float(StopBudget.allow(1100, 0.1, 0, d)).is_equal_approx(0.1, 0.001)  # 첫 기록이 창 밖으로


func test_mode_now_leaves_every_stop_alone() -> void:
	StopBudgetData.get_default().mode = 0
	for i in 6:
		GameTime.stop(get_tree(), 0.1, 0.05)
		_t += 150
	assert_int(StopBudget._log.size()).is_equal(0)
	_t = 20000
	GameTime.stop(get_tree(), 0.1, 0.05)
	_t += 90
	assert_bool(GameTime.is_stopped()).is_true()


func test_budget_skips_ordinary_but_never_named() -> void:
	StopBudgetData.get_default().mode = 1
	var stopped := 0
	for i in 6:  # 0.15초마다 0.1초 멈춤 → 1초에 0.25초까지만
		GameTime.stop(get_tree(), 0.1, 0.05)
		if GameTime.is_stopped():
			stopped += 1
		_t += 150
	assert_int(stopped).is_equal(3)  # 0.1 + 0.1 + 0.05
	GameTime.stop(get_tree(), 0.3, 0.25, 0.0, true)  # 이름 붙은 순간 (마무리 처치 등)
	_t += 250
	assert_bool(GameTime.is_stopped()).is_true()


func test_kill_freeze_switch() -> void:
	var d := StopBudgetData.new()
	d.mode = 1
	assert_bool(d.kill_freeze_on()).is_true()
	d.mode = 2
	assert_bool(d.kill_freeze_on()).is_false()
	assert_bool(d.budget_on()).is_true()


func test_toggle_entry_drives_mode() -> void:
	var tt := load("res://data/feel/test_toggles.tres") as TestTogglesData
	var found := {}
	for e in tt.items:
		if e["id"] == &"hit_stop_budget":
			found = e
	assert_str(found.get("label", "")).is_equal("타격 멈춤")
	assert_array(found["values"]).is_equal([0, 1, 2])
	assert_int(found["default"]).is_equal(0)
	assert_object(load(found["res"])).is_instanceof(StopBudgetData)


## 순신 벰 깜빡임·날려감 (StopBudget.named): '지금'은 늘 이름 붙음, 예산 값에선 출처마다 1초 첫 번째만.
func test_named_sources_first_per_second_only_with_budget() -> void:
	StopBudgetData.get_default().mode = 0
	for i in 3:
		assert_bool(StopBudget.named(&"blink", _t)).is_true()
	StopBudgetData.get_default().mode = 1
	StopBudget.reset()
	assert_bool(StopBudget.named(&"blink", _t)).is_true()
	_t += 300
	assert_bool(StopBudget.named(&"blink", _t)).is_false()
	assert_bool(StopBudget.named(&"knock", _t)).is_true()  # 출처마다 따로
	_t += 800
	assert_bool(StopBudget.named(&"blink", _t)).is_true()  # 1초 지남
