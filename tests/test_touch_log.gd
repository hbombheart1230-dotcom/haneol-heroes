extends GdUnitTestSuite
## 손가락 기록 TouchLog (시험판만): 고리 버퍼, 파일 쓰기, 스스로 찾는 의심 줄(놓침·끊김).

const TEST_DIR := "user://touchlog_test"

var l: TouchLog


func before_test() -> void:
	TouchLog.dir = TEST_DIR
	l = auto_free(TouchLog.new())


func after_test() -> void:
	for n in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(n))
	TouchLog.dir = TouchLog.DIR


func _touch(at: Vector2, pressed: bool, t: float, why := "", dist := 0.0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	l.note(e, t, "-", {"result": why, "dist": dist} if why != "" else {})


func test_ring_keeps_the_newest_rows() -> void:
	for i in TouchLog.MAX_ROWS + 10:
		_touch(Vector2(i, 0), i % 2 == 0, i * 0.01)
	var all := l.ordered()
	assert_int(all.size()).is_equal(TouchLog.MAX_ROWS)
	assert_float(all[0][4]).is_equal(10.0)
	assert_float(all[-1][4]).is_equal(TouchLog.MAX_ROWS + 9.0)


## 못 미친 튕김 뒤 0.3초에 같은 쪽 내닫기 = 놓침 의심. 반대쪽이면 아니다.
func test_scan_finds_a_miss_then_retry_the_same_way() -> void:
	for side: float in [1.0, -1.0]:
		l.rows = []
		_touch(Vector2(300, 600), true, 1.0)
		_touch(Vector2(360, 600), false, 1.08, "거리 부족", 60.0)
		_touch(Vector2(300, 600), true, 1.3)
		_touch(Vector2(300 + 90 * side, 600), false, 1.38, "플릭", 90.0)
		var got := "\n".join(TouchLogScan.find(l.ordered()))
		assert_bool(got.contains("놓침?")).is_equal(side > 0.0)


func test_scan_finds_a_contact_gap() -> void:
	_touch(Vector2(300, 600), true, 1.0)
	_touch(Vector2(302, 601), false, 1.3)
	_touch(Vector2(304, 600), true, 1.33)
	_touch(Vector2(304, 600), false, 1.5)
	_touch(Vector2(304, 600), true, 1.7)  # 0.2초 = 사람이 다시 누름
	var got := TouchLogScan.find(l.ordered())
	assert_int(got.size()).is_equal(1)
	assert_str(got[0]).contains("끊김?")


func test_writes_a_file_with_header_and_rows() -> void:
	_touch(Vector2(300, 600), true, 1.0)
	_touch(Vector2(390, 600), false, 1.07, "플릭", 90.0)
	l.write()
	var text := FileAccess.get_file_as_string(l.path)
	assert_str(text).contains("# device=")
	assert_str(text).contains(TouchLog.COLUMNS)
	assert_str(text).contains("플릭,90")


## 막힌 내닫기(충전 없음)는 기록에 '막힘'으로 남는다.
func test_refused_dash_is_logged_as_refused() -> void:
	var tc: TouchController = auto_free(TouchController.new())
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	tc.player = p
	for charges: int in [0, 1]:
		p.dash.charges = charges
		var e := InputEventScreenTouch.new()
		e.position = Vector2(300, 600)
		e.pressed = true
		tc.handle_event(e, 1.0 + charges)
		var up := InputEventScreenTouch.new()
		up.position = Vector2(400, 600)
		tc.handle_event(up, 1.07 + charges)
		l.note(up, 1.07 + charges, "-", tc.touch_input.last_check)
	assert_int((l.rows[0] as Array).size()).is_equal(13)
	assert_str(str(l.rows[0].back())).is_equal("막힘")
	assert_str(str(l.rows[1].back())).is_equal("나감")



## 누름·뗌 줄에만 다섯 칸이 더 붙는다: 걸린 시작 시간(톡 뒤엔 길다), 설정, 내닫기 칸, 모으기 쿨, 영웅 상태. 뗌은 나가기 전 값. 끌기 줄은 13칸 그대로.
## 기록을 붙인 판과 안 붙인 판의 기술은 같다. 옛 읽기(앞 13칸)는 그대로 읽힌다.
func test_press_rows_carry_hold_sense_charges_cooldown_state() -> void:
	var casts: Array = []
	for logged: bool in [false, true]:
		var r: Node = auto_free(preload("res://tests/charge_cancel_rig.gd").new())
		add_child(r)
		r.setup("yi_sun_sin")
		var send := func(e: InputEvent, t: float) -> void:
			if logged:
				l.before(e, r.ctrl)
			r.ctrl.handle_event(e, t)
			if logged:
				l.note(e, t, "-", {}, r.caster)
		for step: Array in [[true, 1.0], [false, 1.08], [true, 1.2], [false, 2.6], [true, 4.0], [null, 4.02], [false, 4.3]]:
			if step[1] == 4.0:
				r.player.knock.start(HeroKnockData.Knock.FLY, Vector2.LEFT, HeroKnockData.new())
				r.player.dash.charges = 1
			var e: InputEvent
			if step[0] == null:
				e = InputEventScreenDrag.new()
				e.position = Vector2(440, 900)  # 걷기로 바뀜
			else:
				e = InputEventScreenTouch.new()
				e.position = Vector2(400, 900)
				e.pressed = step[0]
			send.call(e, step[1])
		casts.append(r.casts)
	assert_array(casts[1]).is_equal(casts[0])
	assert_array(casts[1]).contains([SkillCaster.Slot.CHARGE])
	assert_array(l.rows.map(func(x: Array) -> int: return x.size())).is_equal([18, 18, 18, 18, 18, 13, 18])
	var kit: SkillKit = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit
	assert_float(float(l.rows[0][13])).is_equal_approx(kit.gesture_hold_threshold, 0.001)
	assert_float(float(l.rows[2][13])).is_equal_approx(kit.gesture_mash_hold_threshold, 0.001)
	assert_float(float(l.rows[3][13])).is_equal_approx(kit.gesture_mash_hold_threshold, 0.001)
	assert_int(l.rows[2][14]).is_equal(GameSettings.charge_start)
	assert_float(l.rows[3][16]).is_equal(0.0)  # 떼면서 쓴 쿨은 그다음 누름부터
	assert_float(l.rows[4][16]).is_greater(0.0)
	assert_int(l.rows[4][15]).is_equal(1)
	assert_str(l.rows[3][17]).is_equal("-")
	assert_str(l.rows[4][17]).is_equal("날림")
	assert_str(l.rows[6][13]).is_equal("")  # 걷기로 바뀐 누름
	l.write()
	var lines := Array(FileAccess.get_file_as_string(l.path).split("\n", false)).filter(func(x: String) -> bool: return not x.begins_with("#"))
	assert_str(lines[0]).starts_with("ms,frame_ms,ev,id,x,y,state,verdict,dist,speed,need,prev,dash,")
	assert_array(lines.map(func(x: String) -> int: return x.split(",").size())).is_equal([18, 18, 18, 18, 18, 18, 13, 18])


## headless(시뮬·시험)에선 HitRecordLog.force를 켠 판에서도 붙지 않는다: 노드도 기록도 없다.
func test_never_attaches_headless_even_when_forced() -> void:
	if DisplayServer.get_name() != "headless":
		return
	var m: Node = auto_free(Node.new())
	var tc := TouchController.new()
	tc.name = "TouchController"
	m.add_child(tc)
	for force: bool in [false, true]:
		HitRecordLog.force = force
		assert_object(TouchLog.attach(m)).is_null()
		assert_int(m.get_child_count()).is_equal(1)
		assert_object(tc.touch_log).is_null()
	HitRecordLog.force = false


## 시각을 직접 넣는 손짓은 실제 시계(_process)의 영향을 받지 않는다: 같은 손짓 = 같은 판정.
func test_real_clock_does_not_reach_a_scripted_touch() -> void:
	var tc: TouchController = auto_free(TouchController.new())
	tc._process(0.016)
	var e := InputEventScreenTouch.new()
	e.position = Vector2(300, 600)
	e.pressed = true
	tc.handle_event(e, Time.get_ticks_usec() / 1_000_000.0 + 0.1)
	assert_float(tc.touch_input.frame_gap).is_equal(0.0)
