extends GdUnitTestSuite
## 폰 프레임 기록기 (FrameLog·FrameLogBook): 느린 프레임만 적고, 판이 끝나면 파일이 남고, 오래된 파일은 지운다.

const TEST_DIR := "user://framelog_test"


## main 장면을 붙이는 시험: 시작 화면·여는 영상을 본 것으로 둔다 (안 그러면 headless Godot이 안 끝남).
func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()
	FrameLog.dir = TEST_DIR
	_clear()


func after_test() -> void:
	_clear()
	FrameLog.force = false
	FrameLog.dir = FrameLog.DIR
	GameSettings.lesson_heroes = PackedStringArray()  # 쓰러진 판의 가르침 패가 뒤 시험에 뜨지 않게
	get_tree().paused = false
	GameTime.reset()


func _clear() -> void:
	for n in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(n))


func test_only_slow_frames_get_a_row_and_info_is_not_asked_for_fast_ones() -> void:
	var book := FrameLogBook.new()
	var asked := [0]
	var info := func() -> Array:
		asked[0] += 1
		return [3, 0, 12]
	book.add(16.0, info)
	book.add(50.0, info)  # 딱 50은 '넘는' 것이 아니다
	book.add(81.5, info)
	assert_int(asked[0]).is_equal(1)
	assert_int(book.slow_count).is_equal(1)
	assert_str(book.lines[0]).is_equal("slow,0.15,81.5,3,0,12")


func test_window_summary_and_text_is_repeatable() -> void:
	var book := FrameLogBook.new()
	var info := func() -> Array: return []
	for i in 1001:
		book.add(10.0, info)
	assert_int(book.lines.size()).is_equal(1)
	assert_str(book.lines[0]).starts_with("sum,")
	var a := book.text(PackedStringArray(["x"]))
	assert_str(book.text(PackedStringArray(["x"]))).is_equal(a)
	assert_str(a).contains("# x\n")


func test_slow_rows_are_capped() -> void:
	var book := FrameLogBook.new()
	var info := func() -> Array: return []
	for i in FrameLogBook.MAX_SLOW + 5:
		book.add(60.0, info)
	assert_int(book.dropped).is_equal(5)
	var slow := Array(book.lines).filter(func(l: String) -> bool: return l.begins_with("slow,"))
	assert_int(slow.size()).is_equal(FrameLogBook.MAX_SLOW)


func test_off_in_headless_unless_forced() -> void:
	if DisplayServer.get_name() == "headless":
		assert_bool(FrameLog.enabled()).is_false()
	FrameLog.force = true
	assert_bool(FrameLog.enabled()).is_true()


func test_old_files_are_pruned() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	for i in FrameLog.KEEP + 3:
		FileAccess.open("%s/run_%03d.csv" % [TEST_DIR, i], FileAccess.WRITE).store_string("a")
	FrameLog.prune()
	var left := Array(DirAccess.get_files_at(TEST_DIR))
	left.sort()
	assert_int(left.size()).is_equal(FrameLog.KEEP)
	assert_str(left[0]).is_equal("run_003.csv")


## 실제 판: 붙고, 프레임마다 세고, 판이 끝나면 칸 수가 맞는 파일이 남는다.
func test_real_run_writes_file_with_matching_columns_on_end() -> void:
	FrameLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("FrameLog") as FrameLog
	assert_object(log).is_not_null()
	log.book.slow_ms = -1.0  # 모든 프레임을 느린 것으로 쳐 줄 모양을 본다
	if main.waiting_pick:
		main.begin_run()
	for i in 30:
		await get_tree().physics_frame
	var before := log.book.slow_count
	main.state.player_died()
	await get_tree().process_frame
	await get_tree().process_frame  # process_frame 신호는 노드 _process보다 먼저 온다
	assert_int(log.book.slow_count).is_equal(before + 1)  # 끝난 그 프레임까지만 한 번
	assert_str(log.path).is_not_empty()
	var text := FileAccess.get_file_as_string(log.path)
	assert_str(text).contains("result=짐")
	var rows := Array(text.split("\n")).filter(func(l: String) -> bool: return l.begins_with("slow,"))
	assert_int(rows.size()).is_greater(0)
	assert_int(rows[0].split(",").size()).is_equal(FrameLogBook.SLOW_COLUMNS.split(",").size())
	main.queue_free()
	await get_tree().process_frame
