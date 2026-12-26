extends GdUnitTestSuite
## 맞은 기록의 자리 줄 (32, HitRecordPos): 영웅·적이 한 틱에 튀면 한 줄, 걷기·내닫기에는 없음, 내닫기 줄에 자리와 구역, 판 끝에 viewmax.

const TEST_DIR := "user://hitlog_pos_test"

var main: Node
var log: HitRecordLog
var sp: EnemySpawner


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()
	HitRecordLog.dir = TEST_DIR
	HitRecordLog.force = true
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	log = main.get_node("HitRecordLog")
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	sp = main.get_node("EnemySpawner")
	sp.active = false
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		(n as Node).free()
	log.lines.clear()


func after_test() -> void:
	main.queue_free()
	await get_tree().process_frame
	for n in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(n))
	HitRecordLog.force = false
	HitRecordLog.dir = HitRecordLog.DIR
	HitLog.cur = null
	get_tree().paused = false
	GameTime.reset()


func _rows(kind: String) -> Array:
	return Array(log.lines).filter(func(l: String) -> bool: return _col(l, "row") == "jump" and _col(l, "kind") == kind)


func _col(line: String, name: String) -> String:
	return line.split(",")[HitRecord.COLUMNS.find(name)]


func test_walk_and_dash_leave_no_jump_but_a_throw_does() -> void:
	var p: Player = main.player
	p.move_input = Vector2.LEFT
	for i in 10:
		await get_tree().physics_frame
	p.move_input = Vector2.ZERO
	p.dash.charges = p.dash.max_charges
	var from := p.global_position
	assert_bool(p.request_dash(Vector2.RIGHT)).is_true()
	var dash: String = Array(log.lines).filter(func(l: String) -> bool: return _col(l, "row") == "dash")[-1]
	assert_str(_col(dash, "x")).is_equal(str(roundi(from.x)))
	assert_str(_col(dash, "y")).is_equal(str(roundi(from.y)))
	assert_str(_col(dash, "zone")).is_equal(str(log.pos.zone(main)))
	for i in 40:
		await get_tree().physics_frame
	assert_array(_rows("body")).is_empty()
	assert_array(_rows("view")).is_empty()
	var was := p.global_position
	p.global_position += Vector2(0, -300) if was.y > 0.0 else Vector2(0, 300)
	for i in 3:
		await get_tree().physics_frame
	assert_int(_rows("body").size()).is_equal(1)
	var l: String = _rows("body")[0]
	assert_int(l.split(",").size()).is_equal(HitRecord.COLUMNS.size())
	assert_float(float(_col(l, "dist"))).is_equal_approx(300.0, 15.0)
	assert_str(_col(l, "note")).contains("from=%s;" % HitRecordPos.cell(was))
	log.write()
	assert_str(log.path).is_not_empty()  # 튄 판은 맞음이 없어도 남긴다


func test_only_foes_on_screen_and_a_limit() -> void:
	var p: Player = main.player
	var c := p.global_position
	var e: Enemy = sp.spawn_at(load("res://data/enemies/archer.tres"), c + Vector2(120, 0))
	e.process_mode = Node.PROCESS_MODE_DISABLED
	var view := func() -> Rect2: return Rect2(c - Vector2(300, 300), Vector2(600, 600))
	var pos := HitRecordPos.new()
	assert_array(pos.step(main, p, [e], view)).is_empty()
	e.global_position = c + Vector2(-40, 0)  # 160px: 돌진도 이만큼은 간다
	assert_array(pos.step(main, p, [e], view)).is_empty()
	e.global_position = c + Vector2(200, 0)
	var rows := pos.step(main, p, [e], view)
	assert_int(rows.size()).is_equal(1)
	if rows.size() == 1:
		assert_str(rows[0]["kind"]).is_equal("foe")
		assert_str(rows[0]["enemy"]).is_equal("archer")
		assert_int(rows[0]["dist"]).is_equal(240)
	e.global_position = c + Vector2(2000, 0)  # 나가는 뜀은 적고
	assert_int(pos.step(main, p, [e], view).size()).is_equal(1)
	e.global_position = c + Vector2(3000, 0)  # 화면 밖끼리는 안 적는다
	assert_array(pos.step(main, p, [e], view)).is_empty()
	for i in 60:
		e.global_position = c + Vector2(250 if i % 2 == 0 else -250, 0)
		pos.step(main, p, [e], view)
	assert_int(pos.foe_lines).is_equal(HitRecordPos.FOE_LINES)


func test_picture_leaving_the_body_is_one_line_and_the_worst_is_kept() -> void:
	var p: Player = main.player
	var pos := HitRecordPos.new()
	var cam := p.global_position
	assert_array(pos.look(p, cam, 1.0 / 60.0)).is_empty()
	var v := p.get_node("PlayerView") as Node2D
	var keep := v.position
	v.position = keep + Vector2(310, 0)
	assert_array(pos.look(p, cam, 1.0 / 60.0).map(func(h: Dictionary) -> String: return h["kind"])).is_equal(["view"])
	assert_array(pos.look(p, cam, 1.0 / 60.0)).is_empty()  # 나가 있는 동안 되풀이하지 않는다
	v.position = keep
	pos.look(p, cam, 1.0 / 60.0)
	assert_array(pos.look(p, cam + Vector2(400, 0), 1.0 / 60.0).map(func(h: Dictionary) -> String: return h["kind"])).is_equal(["cam"])
	assert_int(pos.last_row(p)["dist"]).is_between(300, 320)
