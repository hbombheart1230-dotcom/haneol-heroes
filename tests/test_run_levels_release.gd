extends GdUnitTestSuite
## 다시 하기(reload_current_scene)로 Main이 풀리면 그 판의 RunLevels·ScoreFeed도 풀려야 한다.
## 점수 시계 람다가 멤버 main을 읽던 때는 RunLevels → feed → clock → RunLevels 고리로 판마다 남았다.


func _fake_main() -> Node:
	var m := Node2D.new()
	m.set_script(load("res://scripts/game/main.gd"))
	m.run_config = RunConfig.new()
	m.progress = RunProgress.new(m.run_config)
	return m


func test_run_levels_released_with_main() -> void:
	var m := _fake_main()
	var levels := RunLevels.new(m)
	var lv: WeakRef = weakref(levels)
	var fd: WeakRef = weakref(levels.feed)
	levels = null
	m.free()
	await get_tree().process_frame
	assert_object(lv.get_ref()).override_failure_message("RunLevels가 Main 뒤에도 남음 (람다 고리)").is_null()
	assert_object(fd.get_ref()).override_failure_message("ScoreFeed가 Main 뒤에도 남음").is_null()


func test_score_clock_still_reads_main_state() -> void:
	var m := _fake_main()
	var levels := RunLevels.new(m)
	assert_float(levels.feed.clock.call()).is_equal(0.0)
	assert_bool(levels.feed.active.call()).is_false()
	m.state = GameState.new(60.0)
	m.state.elapsed = 12.5
	assert_float(levels.feed.clock.call()).is_equal(12.5)
	assert_bool(levels.feed.active.call()).is_equal(m.state.is_playing())
	m.free()
	assert_float(levels.feed.clock.call()).is_equal(0.0)  # Main이 먼저 풀려도 터지지 않는다
	assert_bool(levels.feed.active.call()).is_false()
