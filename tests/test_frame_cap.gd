extends GdUnitTestSuite
## 120Hz 화면 그리기 60 묶음 (FrameCap): 120 언저리에서만, headless·빠른 봇·60/90Hz는 그대로.


func test_wants_only_around_120hz() -> void:
	assert_bool(FrameCap.wants(false, 60, 120.0)).is_true()
	assert_bool(FrameCap.wants(false, 60, 119.9)).is_true()
	assert_bool(FrameCap.wants(false, 60, 60.0)).is_false()
	assert_bool(FrameCap.wants(false, 60, 90.0)).is_false()
	assert_bool(FrameCap.wants(false, 60, 144.0)).is_false()


func test_headless_and_fast_bots_untouched() -> void:
	assert_bool(FrameCap.wants(true, 60, 120.0)).is_false()
	assert_bool(FrameCap.wants(false, 240, 120.0)).is_false()


func test_apply_does_nothing_headless() -> void:
	var before := Engine.max_fps
	assert_bool(FrameCap.apply()).is_false()
	assert_int(Engine.max_fps).is_equal(before)


func test_desired_follows_refresh_rate() -> void:
	assert_int(FrameCap.desired(false, 60, 120.0)).is_equal(60)
	assert_int(FrameCap.desired(false, 60, 60.0)).is_equal(0)  # 처음 60으로 보고 → 풀린 채
	assert_int(FrameCap.desired(false, 60, 90.0)).is_equal(0)
	assert_int(FrameCap.desired(true, 60, 120.0)).is_equal(0)


func test_once_capped_stays_capped_at_60_but_releases_at_90_or_above_130() -> void:
	assert_int(FrameCap.desired(false, 60, 120.0, false)).is_equal(60)  # 120 → 묶음
	assert_int(FrameCap.desired(false, 60, 60.0, true)).is_equal(60)  # 화면이 60으로 내려와도 유지
	assert_int(FrameCap.desired(false, 60, 120.0, true)).is_equal(60)  # 다시 120
	assert_int(FrameCap.desired(false, 60, 90.0, true)).is_equal(0)  # 90은 푼다
	assert_int(FrameCap.desired(false, 60, 144.0, true)).is_equal(0)  # 130 위는 푼다
	assert_int(FrameCap.desired(false, 60, 60.0, false)).is_equal(0)  # 처음부터 60이면 안 묶음
	assert_int(FrameCap.desired(true, 60, 60.0, true)).is_equal(0)  # headless는 그대로


func test_watch_node_attaches_and_is_cheap_headless() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	var w := FrameCapWatch.attach(host)
	assert_bool(w.get_parent() == host).is_true()
	w._process(0.016)  # headless: 아무것도 안 묶는다
	assert_bool(FrameCap.is_on()).is_false()


func test_transition_only_when_state_changes() -> void:
	assert_int(FrameCap.transition(false, 60)).is_equal(1)  # 걸림
	assert_int(FrameCap.transition(true, 60)).is_equal(0)  # 이미 걸림: 그대로
	assert_int(FrameCap.transition(true, 0)).is_equal(-1)  # 풀림
	assert_int(FrameCap.transition(false, 0)).is_equal(0)


func test_values_come_from_data_file() -> void:
	var d := FrameCap.data()
	assert_int(d.cap).is_equal(60)
	assert_float(d.min_hz).is_equal(100.0)
	assert_float(d.max_hz).is_equal(130.0)
	assert_float(d.keep_below_hz).is_equal(70.0)
	assert_int(d.watch_ms).is_equal(2000)
	assert_bool(load(FrameCap.PATH) is FrameCap).is_true()
