extends GdUnitTestSuite
## 맞은 기록의 내닫기 줄 (18.3 후보, HitRecordDash): 내닫기를 쓰면 같은 파일에 row=dash 한 줄 — 남은 수(전/후)·가까운 적 거리·
## 가장 가까운 예고 중인 적의 예고까지 초·급. 맞음 줄은 row=hit와 지금 남은 수. 화면 꼬리표(recorded)는 내닫기로 안 뜬다.

const TEST_DIR := "user://hitlog_dash_test"

var _recorded := 0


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
	HitLog.cur = null
	_recorded = 0
	_clear()


func after_test() -> void:
	_clear()
	HitRecordLog.force = false
	HitRecordLog.dir = HitRecordLog.DIR
	HitLog.cur = null
	get_tree().paused = false
	GameTime.reset()


func _clear() -> void:
	for n in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(n))


func _col(line: String, name: String) -> String:
	return line.split(",")[HitRecord.COLUMNS.find(name)]


## 새 칸은 뒤에만 붙었다 (18.1 칸 차례 그대로 — 표 스크립트·옛 파일).
func test_old_columns_keep_their_order() -> void:
	var old := ["t", "wave", "dmg", "cause", "enemy", "rank", "kind", "tag", "ctr", "wind", "floor", "sfx",
		"vis0", "vis", "hid", "behind", "state", "multi", "dist", "lv", "near", "tells"]
	for i in old.size():
		assert_str(String(HitRecord.COLUMNS[i])).is_equal(old[i])
	assert_int(HitRecord.COLUMNS.find("row")).is_equal(old.size())


func test_angle() -> void:
	assert_int(HitRecordDash.angle(Vector2.RIGHT, Vector2(80, 0))).is_equal(0)
	assert_int(HitRecordDash.angle(Vector2.RIGHT, Vector2(0, 80))).is_equal(90)
	assert_int(HitRecordDash.angle(Vector2.RIGHT, Vector2(0, -80))).is_equal(90)
	assert_int(HitRecordDash.angle(Vector2.LEFT, Vector2(80, 0))).is_equal(180)
	assert_str(str(HitRecordDash.angle(Vector2.RIGHT, Vector2.ZERO))).is_equal("")  # 적이 없거나 겹침


func test_real_run_logs_dash_rows() -> void:
	HitRecordLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("HitRecordLog") as HitRecordLog
	assert_object(log).is_not_null()
	if log == null:
		main.queue_free()
		return
	log.recorded.connect(func(_h: Dictionary) -> void: _recorded += 1)
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		(n as Node).free()
	var p: Player = main.player
	# 적 없음: 거리·예고 칸은 비고 급은 '-'
	var n0 := log.lines.size()
	p.dash.charges = p.dash.max_charges
	assert_bool(p.request_dash(Vector2.RIGHT)).is_true()
	assert_int(log.lines.size()).is_equal(n0 + 1)
	if log.lines.size() <= n0:
		main.queue_free()
		return
	var l := log.lines[n0]
	assert_int(l.split(",").size()).is_equal(HitRecord.COLUMNS.size())
	assert_str(_col(l, "row")).is_equal("dash")
	assert_str(_col(l, "hero")).is_equal(String(p.hero.id))
	assert_str(_col(l, "ch_before")).is_equal(str(p.dash.max_charges))
	assert_str(_col(l, "ch")).is_equal(str(p.dash.max_charges - 1))
	assert_str(_col(l, "ch_max")).is_equal(str(p.dash.max_charges))
	assert_str(_col(l, "dist")).is_equal("")
	assert_str(_col(l, "ang")).is_equal("")
	assert_str(_col(l, "tell_s")).is_equal("")
	assert_str(_col(l, "tell_rank")).is_equal("-")
	assert_str(_col(l, "dmg")).is_equal("")  # 맞음 칸은 빈칸
	for i in 40:
		await get_tree().physics_frame  # 내닫기 끝
	# 가까운 졸병(예고 없음) + 먼 정예(예고 0.4초 남음): 거리는 졸병, 예고는 정예
	var elite: Enemy = sp.spawn_at(load("res://data/enemies/waegun_elite.tres"), p.global_position + Vector2(0, 300))
	var grunt: Enemy = sp.spawn_at(load("res://data/enemies/archer.tres"), p.global_position + Vector2(80, 0))
	for e: Enemy in [grunt, elite]:
		e.process_mode = Node.PROCESS_MODE_DISABLED  # 예고 시계를 멈춰 둔다 (EnemyAttack은 적이 돌림)
	elite.attack.data = elite.data.patterns[0]
	elite.attack.state = EnemyAttack.State.WINDUP
	elite.attack._timer = 0.4
	var g_d := roundi(grunt.global_position.distance_to(p.global_position))
	var e_d := roundi(elite.global_position.distance_to(p.global_position))
	p.dash.charges = 1
	n0 = log.lines.size()
	assert_bool(p.request_dash(Vector2.LEFT)).is_true()
	assert_int(log.lines.size()).is_equal(n0 + 1)
	if log.lines.size() <= n0:
		main.queue_free()
		return
	l = log.lines[n0]
	assert_str(_col(l, "ch_before")).is_equal("1")
	assert_str(_col(l, "ch")).is_equal("0")
	assert_str(_col(l, "dist")).is_equal(str(g_d))
	assert_bool(_col(l, "real").is_valid_float()).is_true()
	assert_float(float(_col(l, "ang"))).is_equal_approx(180.0, 2.0)  # 가까운 졸병은 오른쪽, 내닫기는 왼쪽 (먼 정예 쪽이 아님)
	assert_str(_col(l, "tell_s")).is_equal("0.40")
	assert_str(_col(l, "tell_rank")).is_equal("elite")
	assert_str(_col(l, "tell_dist")).is_equal(str(e_d))
	assert_str(_col(l, "enemy")).is_equal("waegun_elite")
	assert_int(_recorded).is_equal(0)  # 내닫기는 화면 꼬리표를 안 낸다
	log.write()
	assert_str(log.path).is_equal("")  # 내닫기 줄만 있으면 파일을 안 쓴다 (최근 KEEP개 자리)
	# 맞음 줄: row=hit, 맞은 순간 남은 수 (기록은 프레임 끝 — 그 사이 다시 차도 맞은 순간 값)
	for i in 40:
		await get_tree().physics_frame
	p.dash.charges = 0
	p._hurt_cd = 0.0
	p.grant_invulnerability(0.0)
	HitLog.cur = grunt
	var hit := p.apply_hit(3, &"arrow")
	HitLog.cur = null
	p.dash.charges = 1  # 프레임 끝 기록 전에 다시 참
	await get_tree().process_frame
	assert_bool(hit).is_true()
	if hit:
		l = log.lines[log.lines.size() - 1]
		assert_str(_col(l, "row")).is_equal("hit")
		assert_str(_col(l, "ch")).is_equal("0")
		assert_bool(_col(l, "real").is_valid_float()).is_true()
		assert_str(_col(l, "ch_before")).is_equal("")
		assert_int(_recorded).is_equal(1)
		log.write()
		assert_str(log.path).is_not_empty()  # 맞음이 있으면 쓴다
	main.queue_free()
	await get_tree().process_frame
