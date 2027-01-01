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
	HitRecordLog.dir = TEST_DIR + "_hit"  # 묶음은 세 폴더를 읽는다: 앞 시험이 남긴 맞은 기록·손 기록이 섞이지 않게
	TouchLog.dir = TEST_DIR + "_touch"
	_clear()


func after_test() -> void:
	_clear()
	FrameLog.force = false
	FrameLog.dir = FrameLog.DIR
	HitRecordLog.dir = HitRecordLog.DIR
	TouchLog.dir = TouchLog.DIR
	GameSettings.lesson_heroes = PackedStringArray()  # 쓰러진 판의 가르침 패가 뒤 시험에 뜨지 않게
	get_tree().paused = false
	GameTime.reset()


func _clear() -> void:
	for d: String in [FrameLog.dir, HitRecordLog.dir, TouchLog.dir]:
		DirAccess.make_dir_recursive_absolute(d)
		for n in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(n))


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
	for i in LogPrune.KEEP + 3:
		FileAccess.open("%s/run_%03d.csv" % [TEST_DIR, i], FileAccess.WRITE).store_string("a")
	FrameLog.prune()
	var left := Array(DirAccess.get_files_at(TEST_DIR))
	left.sort()
	assert_int(left.size()).is_equal(LogPrune.KEEP)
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


## 대장이 풀린 직후에도 뒤쪽 칸이 돈다 (풀린 노드를 만지지 않음).
func test_extra_values_survive_a_freed_boss() -> void:
	FrameLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("FrameLog") as FrameLog
	assert_object(log).is_not_null()
	var boss := Enemy.new()
	log._extra._boss = boss
	boss.free()
	assert_int(log._extra.values(10.0).size()).is_equal(FrameLogExtra.COLUMNS.split(",").size())
	main.queue_free()
	await get_tree().process_frame


## 일부러 30ms 쓰는 노드가 있는 틀: proc_ms가 25 이상 (엔진 모니터가 아니라 그 틀을 직접 잰다).
func test_proc_ms_measures_the_slow_frame_itself() -> void:
	FrameLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("FrameLog") as FrameLog
	log.book.slow_ms = 25.0
	var burner := Node.new()
	var sc := GDScript.new()
	sc.source_code = "extends Node\nvar on := false\nfunc _process(_d):\n\tif on:\n\t\tvar t := Time.get_ticks_usec()\n\t\twhile Time.get_ticks_usec() - t < 30000:\n\t\t\tpass\n"
	sc.reload()
	burner.set_script(sc)
	main.add_child(burner)
	for i in 5:
		await get_tree().process_frame
	burner.set("on", true)
	await get_tree().process_frame
	await get_tree().process_frame
	burner.set("on", false)
	await get_tree().process_frame
	var cols := FrameLogBook.SLOW_COLUMNS.split(",")
	var at := cols.find("proc_ms")
	var best := 0.0
	for l: String in log.book.lines:
		var f := l.split(",")
		if f.size() == cols.size():
			best = maxf(best, float(f[at]))
	assert_float(best).is_greater_equal(25.0)
	main.queue_free()
	await get_tree().process_frame

## "기록 보내기": 새것부터 한 파일로 묶고, 안드로이드가 아니면 까닭을 돌려준다. 묶음 파일은 오래된 것 지우기에 안 걸린다.
func test_share_bundles_newest_first_and_explains_when_it_cannot() -> void:
	assert_str(FrameLogShare.send()).is_equal("기록 없음")
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	for n in ["run_001.csv", "run_002.csv"]:
		FileAccess.open(TEST_DIR.path_join(n), FileAccess.WRITE).store_string("body of " + n)
	var path := FrameLogShare.bundle()
	var text := FileAccess.get_file_as_string(path)
	assert_int(text.find("body of run_002")).is_between(0, text.find("body of run_001") - 1)
	assert_str(FrameLogShare.send()).is_equal("보낼 수 없음")
	FrameLog.prune()
	assert_bool(FileAccess.file_exists(path)).is_true()


## 설정 단추: 켜졌을 때만 눌리고, "만든 이들"·닫기와 겹치지 않고 판 안에 있다.
func test_share_button_sits_inside_panel_without_overlap() -> void:
	var s: SettingsScreen = auto_free(SettingsScreen.new())
	add_child(s)
	s.size = Vector2(720, 1280)
	var r := s.share_rect()
	assert_bool(s.panel_rect().encloses(r)).is_true()
	assert_bool(r.intersects(s.credits_rect())).is_false()
	assert_bool(r.intersects(s.close_rect())).is_false()
	assert_bool(r.intersects(s.exit_rect())).is_false()
	FrameLog.force = true
	s.open()
	s.handle_touch(0, r.get_center(), true)
	s.handle_touch(0, r.get_center(), false)
	assert_bool(s.is_open()).is_true()
	assert_str(s._share_text).is_equal("기록 없음")
	s.close()


func test_sum_line_ends_with_the_kill_fx_average() -> void:
	var book := FrameLogBook.new()
	var info := func() -> Array: return []
	for i in 1001:
		book.add(10.0, info, 40 if i % 2 == 0 else 20)
	assert_str(book.lines[0]).ends_with(",30.0")
	assert_str(FrameLogBook.SUM_COLUMNS).ends_with(",kill_fx_avg")


func test_new_slow_columns_come_last_in_this_order() -> void:
	assert_str(FrameLogExtra.COLUMNS).ends_with(",hand,hand_ids,first_pics,vib_ago_ms,vib_n,snd_n,hz,view_ago_ms,view_n,java_ms,srv_ms")
	assert_str(FrameLogBook.SLOW_COLUMNS).ends_with(FrameLogExtra.COLUMNS)


## 영웅 상태 시간 (12-29): "평타 중 맞은 몫 ÷ 평타 시간 몫"의 아래쪽. 상태가 겹치면 둘 다 센다.
func test_state_lines_split_own_swing_from_enemy_slow_and_bind() -> void:
	var book := FrameLogBook.new()
	var info := func() -> Array: return []
	for i in 1100:
		book.add(10.0, info)
		book.note_state(0.01, FrameLogBook.HeroState.SWING if i < 500 else (FrameLogBook.HeroState.SLOWED | FrameLogBook.HeroState.BOUND if i < 600 else 0))
	assert_int(book.states.size()).is_equal(1)
	assert_str(book.states[0]).starts_with("state,").ends_with(",5.00,1.00,1.00")
	assert_str(book.text(PackedStringArray())).contains("# hero_state game=11.0s swing=45.5% slowed=9.1% bound=9.1%")


func test_hero_state_knows_who_slowed_the_hero() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	assert_int(FrameLog.hero_state(p)).is_equal(0)
	p.slow_for(0.2, 0.35, true)
	assert_int(FrameLog.hero_state(p)).is_equal(FrameLogBook.HeroState.SWING)
	assert_str(HitRecord.state_of(p)).contains("swing")
	p.slow_for(0.2, 0.6)
	assert_int(FrameLog.hero_state(p)).is_equal(FrameLogBook.HeroState.SLOWED)
	assert_str(HitRecord.state_of(p)).not_contains("swing")
	p.cc_guard.root(self, 0.5, 0.1)
	assert_int(FrameLog.hero_state(p)).is_equal(FrameLogBook.HeroState.SLOWED | FrameLogBook.HeroState.BOUND)


## 기준선: 느리지 않은 틀만 있어도 1초마다 base 줄 하나, 진동·소리 시작은 그 1초 몫이고 줄을 쓰면 비워진다.
func test_base_line_every_second_with_outside_counts() -> void:
	FrameLogTally.sec_vib = 0
	FrameLogTally.sec_snd = 0
	FrameLogTally.vib()
	FrameLogTally.vib()
	FrameLogTally.snd()
	var book := FrameLogBook.new()
	for i in 70:
		book.add(16.0, func() -> Array: return [])
	var text := book.text(PackedStringArray())
	var bases: Array = Array(text.split("\n")).filter(func(l: String) -> bool: return l.begins_with("base,"))
	assert_int(bases.size()).is_equal(1)
	var cols: PackedStringArray = (bases[0] as String).split(",")
	assert_int(cols.size()).is_equal(FrameLogBook.BASE_COLUMNS.split(",").size())
	assert_str(cols[5]).is_equal("2")  # vib
	assert_str(cols[6]).is_equal("1")  # snd
	assert_int(FrameLogTally.sec_vib).is_equal(0)


func test_tally_reset_clears_the_last_run_and_hz_is_cached() -> void:
	FrameLogTally.vib()
	FrameLogTally.snd()
	FrameLogTally.reset()
	assert_int(FrameLogTally.vib_n).is_equal(0)
	assert_int(FrameLogTally.snd_n).is_equal(0)
	assert_int(FrameLogTally.sec_vib).is_equal(0)
	assert_int(FrameLogTally.vib_ago_ms()).is_equal(-1)
	var a := FrameLogTally.hz()
	FrameLogTally._hz = 123.0  # 둔 값이 5초 안에는 그대로 나온다
	assert_float(FrameLogTally.hz()).is_equal(123.0)
	FrameLogTally._hz = a
