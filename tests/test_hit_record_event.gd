extends GdUnitTestSuite
## 맞은 기록의 반격·패 줄 (22.1 후보, HitRecordEvent): 반격을 쓰면 row=counter 한 줄 (tag ok/miss), 패를 고르면 row=card 한 줄
## (tag 패 id, lv 그때 경지). 맞음·내닫기 줄은 칸 수·차례가 그대로, 새 칸 없음.


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()
	HitLog.cur = null


func after_test() -> void:
	HitRecordLog.force = false
	HitLog.cur = null
	get_tree().paused = false
	GameTime.reset()


func _col(line: String, name: String) -> String:
	return line.split(",")[HitRecord.COLUMNS.find(name)]


func test_columns_unchanged() -> void:
	assert_int(HitRecord.COLUMNS.size()).is_equal(37)
	assert_str(HitRecord.COLUMNS[35]).is_equal("note")
	assert_str(HitRecord.COLUMNS[36]).is_equal("real")  # 새 칸은 맨 뒤
	assert_str(HitRecord.COLUMNS[31]).is_equal("ang")
	assert_str(HitRecord.COLUMNS[30]).is_equal("insides")
	assert_str(HitRecord.COLUMNS[29]).is_equal("tell_dist")  # 앞 칸 차례는 그대로
	assert_str(HitRecord.header()).is_equal(",".join(HitRecord.COLUMNS))


func test_counter_row_ok_and_miss() -> void:
	var ok := HitRecord.line(HitRecordEvent.counter_row(null, 12.5, "w2", 4, 3))
	assert_int(ok.split(",").size()).is_equal(HitRecord.COLUMNS.size())
	assert_str(_col(ok, "row")).is_equal("counter")
	assert_str(_col(ok, "t")).is_equal("12.50")
	assert_str(_col(ok, "wave")).is_equal("w2")
	assert_str(_col(ok, "lv")).is_equal("4")
	assert_str(_col(ok, "tag")).is_equal("ok")
	assert_str(_col(ok, "dmg")).is_equal("3")
	assert_str(_col(ok, "enemy")).is_equal("")
	var miss := HitRecord.line(HitRecordEvent.counter_row(null, 1.0, "boss", 1, 0))
	assert_str(_col(miss, "tag")).is_equal("miss")
	assert_str(_col(miss, "dmg")).is_equal("0")


func test_card_row() -> void:
	var u := UpgradeDef.new()
	u.id = &"test_card"
	var l := HitRecord.line(HitRecordEvent.card_row(null, 30.0, "w3", 5, u, false))
	assert_int(l.split(",").size()).is_equal(HitRecord.COLUMNS.size())
	assert_str(_col(l, "row")).is_equal("card")
	assert_str(_col(l, "tag")).is_equal("test_card")
	assert_str(_col(l, "kind")).is_equal("pick")
	assert_str(_col(l, "lv")).is_equal("5")
	assert_str(_col(HitRecord.line(HitRecordEvent.card_row(null, 0.0, "-", 1, u, true)), "kind")).is_equal("major")


func test_hit_and_dash_line_format_unchanged() -> void:
	var h := {"t": 1.0, "wave": "w1", "dmg": 2, "cause": "arrow", "enemy": "archer", "rank": "grunt", "kind": "projectile",
		"tag": "화살", "ctr": "-", "wind": 0.5, "floor": 1, "sfx": 0, "vis0": 1, "vis": 1, "hid": 0, "behind": 0, "state": "-",
		"multi": 0, "dist": 100, "lv": 2, "near": 1, "tells": 0, "row": "hit", "hero": "yi_sun_sin", "ch": 2, "ch_max": 4}
	assert_str(HitRecord.line(h)).is_equal(
		"1.00,w1,2,arrow,archer,grunt,projectile,화살,-,0.50,1,0,1,1,0,0,-,0,100,2,1,0,hit,yi_sun_sin,2,4,,,,,,,,,,,")  # 맨 뒤 빈칸 일곱 = insides·ang (31)·x·y·zone·note (32)·real (37)


## 진짜 판: skill_cast(COUNTER)·패 고르기가 줄이 된다. 반격 아닌 칸은 줄이 없다.
func test_real_run_logs_counter_and_card() -> void:
	HitRecordLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("HitRecordLog") as HitRecordLog
	assert_object(log).is_not_null()
	if log == null:
		main.queue_free()
		return
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	var p: Player = main.player
	var caster := p.get_node("SkillCaster") as SkillCaster
	assert_bool(main.seal_choice.chosen.is_connected(log._on_card)).is_true()
	var n0 := log.lines.size()
	caster.skill_cast.emit(SkillCaster.Slot.TAP, 2)
	assert_int(log.lines.size()).is_equal(n0)
	caster.skill_cast.emit(SkillCaster.Slot.COUNTER, 2)
	caster.skill_cast.emit(SkillCaster.Slot.COUNTER, 0)
	assert_int(log.lines.size()).is_equal(n0 + 2)
	if log.lines.size() >= n0 + 2:
		assert_str(_col(log.lines[n0], "row")).is_equal("counter")
		assert_str(_col(log.lines[n0], "tag")).is_equal("ok")
		assert_str(_col(log.lines[n0], "hero")).is_equal(String(p.hero.id))
		assert_str(_col(log.lines[n0 + 1], "tag")).is_equal("miss")
	var u := UpgradeDef.new()
	u.id = &"test_card"
	main.progress.level = 7
	log._on_card(u, true)
	assert_int(log.lines.size()).is_equal(n0 + 3)
	if log.lines.size() >= n0 + 3:
		var l := log.lines[n0 + 2]
		assert_str(_col(l, "row")).is_equal("card")
		assert_str(_col(l, "tag")).is_equal("test_card")
		assert_str(_col(l, "kind")).is_equal("major")
		assert_str(_col(l, "lv")).is_equal("7")
	# 패 화면이 떠 있는 동안(트리 멈춤)에도 판 상태는 playing — 패 줄이 막히지 않는다
	get_tree().paused = true
	log._on_card(u, false)
	get_tree().paused = false
	assert_int(log.lines.size()).is_equal(n0 + 4)
	# 맞음 없이는 파일을 안 쓴다 (반격·패 줄만 있는 판이 최근 KEEP개를 밀지 않게)
	log.write()
	assert_str(log.path).is_equal("")
	main.queue_free()


func _snap(over := {}) -> Dictionary:
	var s := {"tag": "banners", "enemy": "waki", "answering": false, "left": 0, "ok": 0, "fail": 0, "c_ok": 0, "c_miss": 0, "c_open": -1.0}
	s.merge(over, true)
	return s


## 답 창이 열리고 → 물체 하나 깨짐(part) → 다 깸(ok, 열린 뒤 초). 처음 본 상태의 옛 셈은 줄이 아니다.
func test_answer_step_part_then_ok() -> void:
	var st := {}
	assert_array(HitRecordAnswer.step(st, _snap({"ok": 3}), 5.0)).is_empty()
	assert_array(HitRecordAnswer.step(st, _snap({"ok": 3, "answering": true, "left": 3}), 10.0)).is_empty()
	var e1 := HitRecordAnswer.step(st, _snap({"ok": 3, "answering": true, "left": 2}), 11.5)
	assert_int(e1.size()).is_equal(1)
	assert_str(e1[0]["kind"]).is_equal("part")
	assert_float(e1[0]["secs"]).is_equal_approx(1.5, 0.001)
	var e2 := HitRecordAnswer.step(st, _snap({"ok": 4}), 12.0)
	assert_int(e2.size()).is_equal(1)
	assert_str(e2[0]["kind"]).is_equal("ok")
	assert_float(e2[0]["secs"]).is_equal_approx(2.0, 0.001)
	assert_array(HitRecordAnswer.step(st, _snap({"ok": 4}), 13.0)).is_empty()  # 끝난 뒤 다시 안 적는다


func test_answer_step_timeout_is_miss_and_small_is_ignored() -> void:
	var st := {}
	HitRecordAnswer.step(st, _snap(), 0.0)
	HitRecordAnswer.step(st, _snap({"answering": true, "left": 2}), 1.0)
	var e := HitRecordAnswer.step(st, _snap({"fail": 1}), 5.0)
	assert_int(e.size()).is_equal(1)
	assert_str(e[0]["kind"]).is_equal("miss")
	assert_float(e[0]["secs"]).is_equal_approx(4.0, 0.001)
	assert_array(HitRecordAnswer.step({}, {}, 1.0)).is_empty()  # 답 없는 우두머리


func test_answer_step_counter_ok_and_miss() -> void:
	var st := {}
	HitRecordAnswer.step(st, _snap({"tag": "counter"}), 0.0)
	var a := HitRecordAnswer.step(st, _snap({"tag": "counter", "c_ok": 1, "c_open": 2.0}), 2.4)
	assert_str(a[0]["kind"]).is_equal("ok")
	assert_float(a[0]["secs"]).is_equal_approx(0.4, 0.001)
	var b := HitRecordAnswer.step(st, _snap({"tag": "counter", "c_ok": 1, "c_miss": 1}), 5.0)
	assert_str(b[0]["kind"]).is_equal("miss")
	assert_str(str(b[0]["secs"])).is_equal("")


func test_answer_row_columns() -> void:
	var l := HitRecord.line(HitRecordEvent.answer_row(null, 40.0, "boss", 6, {"tag": "banners", "enemy": "waki", "kind": "ok", "secs": 2.5}))
	assert_int(l.split(",").size()).is_equal(HitRecord.COLUMNS.size())
	assert_str(_col(l, "row")).is_equal("answer")
	assert_str(_col(l, "tag")).is_equal("banners")
	assert_str(_col(l, "enemy")).is_equal("waki")
	assert_str(_col(l, "kind")).is_equal("ok")
	assert_str(_col(l, "wind")).is_equal("2.50")


## 회복·막기 줄 (12-24): 어디서 찼는지 가르고, 진짜 판에서 되찾기·탕약·그 밖과 막기가 한 줄씩 적힌다.
func test_heal_source_names() -> void:
	assert_str(HitRecordHeal.source(true, true, false, false)).is_equal("rally")
	assert_str(HitRecordHeal.source(false, true, false, true)).is_equal("potion")
	assert_str(HitRecordHeal.source(false, false, true, false)).is_equal("plum")
	assert_str(HitRecordHeal.source(false, false, false, true)).is_equal("level")
	assert_str(HitRecordHeal.source(false, false, false, false)).is_equal("other")


func test_real_run_logs_heal_and_guard() -> void:
	var run := FightRng._run
	HitRecordLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("HitRecordLog") as HitRecordLog
	assert_object(log).is_not_null()
	assert_int(FightRng._run).is_equal(run + 1)  # 장면이 열리면 새 판 (판마다 다른 항아리, test_jar_seed)
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	var p: Player = main.player
	PlayerGuard.add_bonus(p, 2)
	await get_tree().process_frame
	await get_tree().process_frame  # 늘어난 막기를 기록이 본 뒤에 막는다
	var n0 := log.lines.size()
	p.health.current = 10
	p.health.heal(7)
	main.breakables.potion_taken.emit(Vector2.ZERO, 7)
	PlayerGuard.block(p)
	await get_tree().process_frame
	await get_tree().process_frame
	var rows := Array(log.lines.slice(n0)).filter(func(l: String) -> bool: return _col(l, "row") in ["heal", "guard"])
	assert_int(rows.size()).is_equal(2)
	for l: String in rows:
		if _col(l, "row") == "heal":
			assert_str(_col(l, "tag")).is_equal("potion")
			assert_str(_col(l, "dmg")).is_equal("7")
		else:
			assert_str(_col(l, "tag")).starts_with("left_")
	main.queue_free()


## 경지가 오르며 찬 것은 네 영웅 모두 level (12-24): 친 타에 적이 쓰러져 오르면 HeroRally.from이 서 있어 되찾기로 적히던 것.
## 되찾기는 그 규칙을 쥔 광개토가 때려서 찬 것만 rally.
func test_level_heal_is_level_for_all_heroes() -> void:
	HitRecordLog.force = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var log := main.get_node_or_null("HitRecordLog") as HitRecordLog
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	var p: Player = main.player
	for id: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		p.hero = load("res://data/heroes/%s.tres" % id)
		p.health.current = 10
		var tags: Array = []
		for rally: bool in [false, true]:  # 경지 오름, 그다음 그냥 때려서 찬 것
			var n0 := log.lines.size()
			HeroRally.from = p
			if rally:
				p.health.heal(3)
			else:
				main.progress.add_xp(main.progress.xp_to_next() - main.progress.xp)
			HeroRally.from = null
			await get_tree().process_frame
			await get_tree().process_frame
			for l: String in Array(log.lines.slice(n0)).filter(func(x: String) -> bool: return _col(x, "row") == "heal"):
				tags.append(_col(l, "tag"))
		assert_array(tags).override_failure_message("%s %s" % [id, tags]).is_equal(["level", "rally" if id == "gwanggaeto" else "other"])
	main.queue_free()
