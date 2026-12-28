extends GdUnitTestSuite
## 놀이 기록의 흐름 줄 (12-28, HitRecordMore): 5초마다 체력 줄, 물결마다 기술별 준 피해 줄, 끝난 까닭 줄, 파일 머리의 빌드. 시뮬·출시판에서는 꺼짐.

const DIR := "user://hitlog_more_test"


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()
	HitRecordLog.dir = DIR
	FrameLog.dir = DIR + "_frame"
	TouchLog.dir = DIR + "_touch"
	_clear()
	HitLog.cur = null
	HeroRally.from = null
	DealtBy.tag = &""


func after_test() -> void:
	_clear()
	HitRecordLog.force = false
	HitRecordMore.force = false
	HitRecordLog.dir = HitRecordLog.DIR
	FrameLog.dir = FrameLog.DIR
	TouchLog.dir = TouchLog.DIR
	DealtBy.on = false
	DealtBy.tag = &""
	HeroRally.from = null
	HitLog.cur = null
	GameSettings.lesson_heroes = PackedStringArray()
	get_tree().paused = false
	GameTime.reset()


func _clear() -> void:
	for d: String in [HitRecordLog.dir, FrameLog.dir, TouchLog.dir]:
		DirAccess.make_dir_recursive_absolute(d)
		for n in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(n))


func _col(line: String, name: String) -> String:
	return line.split(",")[HitRecord.COLUMNS.find(name)]


func _rows(lines: Array, row: String) -> Array:
	return lines.filter(func(l: String) -> bool: return l.split(",").size() == HitRecord.COLUMNS.size() and _col(l, "row") == row)


func _open() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	return main


func test_build_stamp() -> void:
	assert_str(BuildStamp.text("33.83.test-14796bf54")).is_equal("vc=83 sha=14796bf54 build=33.83.test-14796bf54")
	assert_str(BuildStamp.text("33.1.84.test-0a1b2c3")).starts_with("vc=84 sha=0a1b2c3 ")
	assert_str(BuildStamp.text("33.83")).starts_with("vc=83 sha=- ")
	assert_str(BuildStamp.text("32")).is_equal("vc=- sha=- build=32")
	assert_str(BuildStamp.text("")).is_equal("vc=- sha=- build=-")


## 시뮬이 켜는 HitRecordLog.force만으로는 (화면 없음) 흐름 줄도 적의 피해 신호도 붙지 않는다.
func test_sims_get_nothing_new() -> void:
	if DisplayServer.get_name() != "headless":
		return
	HitRecordLog.force = true
	assert_bool(HitRecordMore.enabled()).is_false()
	var main := await _open()
	var log := main.get_node("HitRecordLog") as HitRecordLog
	assert_object(log.more).is_null()
	assert_bool(DealtBy.on).is_false()
	assert_str(String(DealtBy.enter(main.player, &"haeil"))).is_equal("")
	assert_str(String(DealtBy.tag)).is_equal("")
	main.queue_free()
	await get_tree().process_frame


func test_segments() -> void:
	assert_str(HitRecordMore.segment(null)).is_equal("")
	var w := WaveRunner.new(WaveSetData.new())
	assert_str(HitRecordMore.segment(w)).is_equal("")
	w.index = 2
	w.phase = WaveRunner.Phase.RUN
	assert_str(HitRecordMore.segment(w)).is_equal("w3")
	w.phase = WaveRunner.Phase.BOSS_WAIT
	assert_str(HitRecordMore.segment(w)).is_equal("")
	w.phase = WaveRunner.Phase.BOSS
	assert_str(HitRecordMore.segment(w)).is_equal("boss")


## 실제 판: 체력 줄 → 준 피해(평타·기술·그밖, 떼와 정예 나눔) → 물결이 끝나면 줄 → 도중 저장은 part·open → 쓰러지면 lose와 마지막 맞음.
func test_real_run() -> void:
	HitRecordLog.force = true
	HitRecordMore.force = true
	var main := await _open()
	var log := main.get_node("HitRecordLog") as HitRecordLog
	assert_object(log.more).is_not_null()
	var sp: EnemySpawner = main.spawner
	sp.active = false
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		(n as Node).free()
	var p: Player = main.player
	p.process_mode = Node.PROCESS_MODE_DISABLED  # 자동 평타가 끼지 않게
	log.more._sum.clear()
	log.more._seg = "w3"
	sp.waves.index = 2
	sp.waves.phase = WaveRunner.Phase.RUN
	var grunt: Enemy = sp.spawn_at(load("res://data/enemies/archer.tres"), p.global_position + Vector2(300, 0))
	var elite: Enemy = sp.spawn_at(load("res://data/enemies/waegun_elite.tres"), p.global_position + Vector2(0, 300))
	for e: Enemy in [grunt, elite]:
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.health.max = 1000
		e.health.current = 1000
	await get_tree().process_frame
	await get_tree().process_frame
	var ctx := (p.get_node("SkillCaster") as SkillCaster).context()
	ctx.skill = SkillDef.new()
	ctx.skill.id = &"test_skill"
	ctx.hit(grunt, 40, false)
	ctx.hit(elite, 70, false)
	assert_str(String(DealtBy.tag)).is_equal("")  # 되돌림
	elite.health.damage(5)  # 표시 없음 = 불·장치
	# 준 피해가 아닌 것: 처치 연출의 정리. 필살 답 물체는 떼와 따로
	var swept: Enemy = sp.spawn_at(load("res://data/enemies/archer.tres"), p.global_position + Vector2(-300, 0))
	var prop: Enemy = sp.spawn_at(load("res://data/enemies/archer.tres"), p.global_position + Vector2(0, -300))
	await get_tree().process_frame
	await get_tree().process_frame
	swept.set_meta(BossFlag.NO_CREDIT, true)
	swept.health.kill()
	prop.add_to_group(BossPilsalAnswer.GROUP)
	prop.health.damage(1)
	assert_int(int(log.more._sum["prop"]["other"])).is_equal(1)
	assert_int(log.more._sum["grunt"].size()).is_equal(1)
	log.more._sum.erase("prop")
	prop.free()
	# 기술 탄에는 그 기술 이름이 붙는다
	var shot := ctx.spawn_projectile_configured(func(_s: Projectile) -> void: pass)
	assert_str(String(shot.get_meta(DealtBy.SHOT, &""))).is_equal("test_skill")
	shot.free()
	var done_grunt := 1000 - grunt.health.current
	var done_elite := 1000 - elite.health.current
	# 체력 줄
	log.more._next = log.now
	await get_tree().process_frame
	await get_tree().process_frame
	var vital := _rows(Array(log.lines), "vital")
	assert_int(vital.size()).is_equal(1)
	if vital.size() == 1:
		assert_str(_col(vital[0], "wave")).is_equal("")  # 물결 길이를 재는 도구가 읽지 않게
		assert_str(_col(vital[0], "tag")).is_equal("w3")
		assert_str(_col(vital[0], "note")).starts_with("hp=%d/%d|foes=2" % [p.health.current, p.health.max])
	# 도중 저장: part와 open이 파일에만 있고 줄 목록에는 없다
	log._hits = 1
	log.write()
	var text := Array(FileAccess.get_file_as_string(log.path).strip_edges().split("\n"))
	assert_str(text[0]).contains(" vc=")
	assert_str(text[0]).contains(" sha=")
	assert_str(text[1]).is_equal(HitRecord.header())
	assert_str(_col(text[-1], "row")).is_equal("end")
	assert_str(_col(text[-1], "kind")).is_equal("open")
	assert_int(_rows(text, "dealt").filter(func(l: String) -> bool: return _col(l, "kind") == "part").size()).is_equal(2)
	assert_int(_rows(Array(log.lines), "dealt").size()).is_equal(0)
	# 물결 끝
	sp.waves.phase = WaveRunner.Phase.GAP
	await get_tree().process_frame
	await get_tree().process_frame
	var dealt := _rows(Array(log.lines), "dealt")
	assert_int(dealt.size()).is_equal(2)
	if dealt.size() == 2:
		assert_str(_col(dealt[0], "rank")).is_equal("grunt")
		assert_str(_col(dealt[0], "note")).is_equal("test_skill:%d" % done_grunt)
		assert_str(_col(dealt[1], "rank")).is_equal("elite")
		assert_str(_col(dealt[1], "dmg")).is_equal(str(done_elite))
		assert_str(_col(dealt[1], "note")).starts_with("test_skill:")
		assert_str(_col(dealt[1], "note")).contains("|other:")
		assert_str(_col(dealt[1], "tag")).is_equal("w3")
		assert_str(_col(dealt[1], "kind")).is_equal("done")
		assert_int(dealt[1].split(",").size()).is_equal(HitRecord.COLUMNS.size())
	# 맞고 쓰러짐
	p.process_mode = Node.PROCESS_MODE_INHERIT
	p._hurt_cd = 0.0
	p.grant_invulnerability(0.0)
	HitLog.cur = grunt
	var hit := p.apply_hit(3, &"arrow")
	HitLog.cur = null
	await get_tree().process_frame
	assert_bool(hit).is_true()
	main.state.player_died()
	await get_tree().process_frame
	await get_tree().process_frame
	text = Array(FileAccess.get_file_as_string(log.path).strip_edges().split("\n"))
	var end := _rows(text, "end")
	assert_int(end.size()).is_equal(1)  # 고쳐 쓰므로 늘 하나
	assert_str(_col(text[-1], "kind")).is_equal("lose")
	assert_str(_col(text[-1], "cause")).is_equal("arrow")
	assert_str(_col(text[-1], "enemy")).is_equal("archer")
	main.queue_free()
	await get_tree().process_frame


## 그만둠: 설정을 열어 저장한 뒤 나가면 open이 quit로 바뀐다. 이긴 판은 나가도 win 그대로.
func test_quit_and_win() -> void:
	HitRecordLog.force = true
	HitRecordMore.force = true
	for win: bool in [false, true]:
		var main := await _open()
		var log := main.get_node("HitRecordLog") as HitRecordLog
		log._hits = 1
		log.lines.append(HitRecord.line({"row": "hit"}))
		log._dirty = true
		log.write()
		var path := log.path
		assert_str(FileAccess.get_file_as_string(path)).contains(",open,")
		if win:
			main.state.boss_defeated()
			await get_tree().process_frame
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		var text := FileAccess.get_file_as_string(path).strip_edges().split("\n")
		assert_str(_col(text[-1], "kind")).is_equal("win" if win else "quit")
		assert_bool(DealtBy.on).is_false()


## 부른 동료·기본 공격·패의 덤 타·장치를 가른다.
func test_who() -> void:
	assert_str(DealtBy.who()).is_equal("other")
	var p := auto_free(Player.new()) as Player
	HeroRally.from = p
	assert_str(DealtBy.who()).is_equal("card")
	DealtBy.on = true
	var was := DealtBy.enter(p, DealtBy.BASIC)
	assert_str(DealtBy.who()).is_equal("basic")
	var was2 := DealtBy.enter(p, &"haeil")
	assert_str(DealtBy.who()).is_equal("haeil")
	DealtBy.leave(was2)
	assert_str(DealtBy.who()).is_equal("basic")
	DealtBy.leave(was)
	p.set_meta(&"ally_hero", true)
	was = DealtBy.enter(p, &"haeil")
	assert_str(DealtBy.who()).is_equal("ally")
	DealtBy.leave(was)


## 묶음: 손가락 기록은 최근 두 판(아주 짧은 판은 안 셈), 크기 안에서 맞은 기록·프레임 기록을 새 판부터 번갈아.
func test_bundle_fits_many_runs() -> void:
	for i in 5:
		_put(TouchLog.dir, i, 400000)
	_put(TouchLog.dir, 5, 300)
	for i in 40:
		_put(HitRecordLog.dir, i, 35000)
		_put(FrameLog.dir, i, 5000)
	var path := FrameLogShare.bundle()
	var text := FileAccess.get_file_as_string(path)
	assert_int(text.to_utf8_buffer().size()).is_less_equal(FrameLogShare.MAX_BYTES)
	assert_str(text).starts_with("# 보낸 빌드 vc=")
	var touch := HitRecordLog.dir.get_file().trim_suffix("_test") + "_test_touch"
	assert_int(text.count("## %s/" % touch)).is_equal(3)
	assert_str(text).contains("## %s/run_004.csv" % touch)
	assert_str(text).not_contains("## %s/run_002.csv" % touch)
	var hits := text.count("## %s/" % HitRecordLog.dir.get_file())
	assert_int(hits).is_between(25, 40)
	assert_int(text.count("## %s/" % FrameLog.dir.get_file())).is_between(hits - 1, 40)  # 마지막 한 판은 맞은 기록만 들 수 있다
	assert_str(text).contains("## %s/run_039.csv" % HitRecordLog.dir.get_file())


func _put(d: String, i: int, size: int) -> void:
	var f := FileAccess.open("%s/run_%03d.csv" % [d, i], FileAccess.WRITE)
	f.store_string("x".repeat(size))
	f.close()
