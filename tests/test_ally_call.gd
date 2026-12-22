extends GdUnitTestSuite
## 아군 장면 부르기 단추 (사용자 20.10 "아군 효과는 함께 싸우기 처럼 버튼으로 하자", 12-17): 충전·횟수 (AllyCallRules),
## 단추 모드면 장면이 저절로 오지 않고 부를 때 한 번 (SetPieceTrigger.ask), 자리가 함께 싸우기·기술 단추와 겹치지 않음.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SET_PIECES := ["hansan_crane_wing", "myeongnyang_anwi", "noryang_joint_fire", "yodong_sukgun", "gyeongbok_juhwa",
	"tsushima_gihae", "four_garrisons_pajeo", "chochungdo_butterflies", "ojuk_dream_dragon", "mukpodo_ripe_grapes",
	"manchuria_samjogo", "silla_relief_host"]

var _now := 100.0
var _live0 := 0


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	EnemyAttack.active_windups = 0
	SetPieceHush.reset()
	_live0 = AllyCallButton.live


func after_test() -> void:
	EnemyAttack.clock = Callable()
	SetPieceHush.reset()
	AllyCallButton.live = _live0
	for n in get_children():
		if n is StageHazards:
			n.free()


func _data(charge: float, uses: int) -> AllyCallData:
	var d := AllyCallData.new()
	d.charge_time = charge
	d.uses = uses
	d.recharge_time = 30.0
	return d


func test_charges_with_fight_time_and_keeps_until_used() -> void:
	var r := AllyCallRules.new(_data(120.0, 1))
	assert_bool(r.use()).is_false()
	for i in 119:
		assert_bool(r.tick(1.0)).is_false()
	assert_float(r.fill()).is_equal_approx(119.0 / 120.0, 0.001)
	assert_bool(r.tick(1.0)).is_true()  # 막 찼다: 한 번만 알린다
	for i in 300:  # 물결이 지나도 남는다
		assert_bool(r.tick(1.0)).is_false()
	assert_bool(r.ready()).is_true()
	assert_bool(r.use()).is_true()
	assert_int(r.left()).is_equal(0)
	assert_bool(r.tick(500.0)).is_false()
	assert_bool(r.use()).is_false()


func test_more_uses_recharge() -> void:
	var r := AllyCallRules.new(_data(10.0, 2))
	r.tick(10.0)
	assert_bool(r.use()).is_true()
	assert_bool(r.ready()).is_false()
	r.tick(29.0)
	assert_bool(r.ready()).is_false()
	r.tick(1.0)
	assert_bool(r.use()).is_true()
	assert_int(r.left()).is_equal(0)


func test_default_values() -> void:
	var d := load(AllyCallData.PATH) as AllyCallData
	assert_float(d.charge_time).is_equal(0.0)  # 12-21: 처음부터 찬 채
	assert_int(d.uses).is_equal(1)
	assert_float(d.recharge_time).is_equal(90.0)


func test_starts_full_and_stays_ready_until_used() -> void:
	var r := AllyCallRules.new(load(AllyCallData.PATH) as AllyCallData)
	assert_bool(r.ready()).is_true()  # 판 시작부터
	assert_bool(r.tick(1.0)).is_false()  # '막 찼다'는 안 옴 — 단추가 처음 보일 때 따로 알린다
	assert_bool(r.use()).is_true()
	assert_bool(r.ready()).is_false()
	assert_int(r.left()).is_equal(0)


func test_start_full_then_recharge_after_use() -> void:
	var d := _data(0.0, 2)
	var r := AllyCallRules.new(d)
	assert_bool(r.ready()).is_true()
	assert_bool(r.use()).is_true()
	assert_bool(r.ready()).is_false()  # 쓴 뒤 다시 차는 시간은 그대로
	assert_bool(r.tick(29.0)).is_false()
	assert_bool(r.tick(1.0)).is_true()
	assert_bool(r.use()).is_true()


## 처음부터 찬 단추는 첫 물결·구역 사이에도 눌린다: 모든 역사 장면이 적·우두머리 없이 일찍 불려도 한 번 정상으로 열리고 끝난다.
func test_every_set_piece_opens_when_called_at_the_first_wave() -> void:
	for n: String in SET_PIECES:
		AllyCallButton.live = 1
		SetPieceTrigger._done.clear()
		var hz := _host(false)
		hz.setup([load("res://data/stages/setpieces/%s.tres" % n)] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		ev.set_piece.ask()
		_run(ev, 80)
		assert_int(ev.strikes).override_failure_message(n).is_equal(1)
		_run(ev, 300)  # 한 번만
		assert_int(ev.strikes).override_failure_message(n).is_equal(1)
		hz.free()


func _host(last_wave: bool) -> StageHazards:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = YI
	p.set_physics_process(false)
	hz.player = p
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	var ws := WaveSetData.new()
	ws.waves = [WaveData.new(), WaveData.new()] as Array[WaveData]
	sp.waves = WaveRunner.new(ws)
	sp.waves.index = 1 if last_wave else 0
	sp.waves.phase = WaveRunner.Phase.RUN
	hz.spawner = sp
	return hz


func _run(ev: BattleEvent, steps: int) -> void:
	for i in steps:
		ev._physics_process(0.1)
		_now += 0.1


func test_button_mode_waits_for_the_press() -> void:
	AllyCallButton.live = 1
	var hz := _host(true)
	hz.setup([load("res://data/stages/setpieces/hansan_crane_wing.tres")] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	assert_bool(ev.is_in_group(BattleEvent.SET_PIECE_GROUP)).is_true()
	_run(ev, 200)  # 마지막 물결이어도 저절로 오지 않는다
	assert_int(ev.strikes).is_equal(0)
	ev.set_piece.ask()
	_run(ev, 60)
	assert_int(ev.strikes).is_equal(1)
	_run(ev, 300)  # 한 번만
	assert_int(ev.strikes).is_equal(1)


func test_no_button_keeps_old_rule() -> void:
	AllyCallButton.live = 0
	var hz := _host(true)
	hz.setup([load("res://data/stages/setpieces/hansan_crane_wing.tres")] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	SetPieceTrigger._done.clear()
	_run(ev, 60)
	assert_int(ev.strikes).is_equal(1)
	hz.free()


func test_every_set_piece_has_a_button_face() -> void:
	for n: String in SET_PIECES:
		var d := load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData
		assert_object(d.call_icon).override_failure_message(n).is_not_null()
		assert_str(d.call_name).override_failure_message(n).is_not_empty()


## 오른쪽 아래 줄 (사용자 12-18): [함께 싸우기][아군 부르기][기술 표시 원 셋 (오른쪽 끝에서 60·144·228, 아래 끝에서 74, 반지름 32, 이름 글자 폭 80)].
## 왼쪽 아래 내닫기 칸 (48 + 56·i, 아래 끝에서 64, 반지름 20 + 걸음 고리·빛 ≈ 30) — 순신 4칸이 가장 길다 (사용자 20.11 겹침).
## 누름 영역 사이 = 두 반지름 합 + 12px. 16:9 · S20 · Fold 7 겉 화면(아주 긴 세로) · 안 화면(거의 정사각) · 큰 기술 단추 모드 모두.
func test_button_row_clears_summon_skills_and_dash_pips() -> void:
	var d := load(AllyCallData.PATH) as AllyCallData
	var hs := HomeSummonData.get_default()
	var rr := d.radius + HomeSummonData.RIM
	var sr := hs.button_radius + HomeSummonData.RIM
	assert_float(d.radius).is_equal(hs.button_radius)  # 둘이 같은 크기
	for vp: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1730), Vector2(1170, 1280)]:
		for big in [false, true]:
			var c := d.center(vp, big)
			var sc := hs.button_center(vp, big)
			assert_float(c.distance_to(sc)).override_failure_message("summon %s %s" % [vp, big]).is_greater_equal(rr + sr + 12.0)
			assert_float(sc.x).override_failure_message("summon left %s %s" % [vp, big]).is_less(c.x)  # 함께 싸우기가 왼쪽
			assert_float(c.y).is_equal_approx(sc.y, 0.01)  # 가로로 나란히, 아래 끝 맞춤
			assert_float(c.x).override_failure_message("right half %s %s" % [vp, big]).is_greater(vp.x * 0.5)  # 한 손: 오른쪽 무리
			assert_float(c.x + rr).is_less(vp.x - 8.0)
			if big:
				assert_float(c.distance_to(vp - Vector2(170, 300))).is_greater(110.0 * 1.3 + d.radius + 12.0)  # 큰 기술 단추 누름 영역
				assert_float(sc.distance_to(vp - Vector2(170, 300))).is_greater(110.0 * 1.3 + hs.button_radius + 12.0)
			else:
				for x in [60.0, 144.0, 228.0]:
					assert_float(c.distance_to(vp - Vector2(x, 74))).is_greater(32.0 + rr + 12.0)
				assert_float(c.x + rr).override_failure_message("skill names %s" % vp).is_less_equal(vp.x - 228.0 - 40.0)  # 이름 글자 폭 80보다 왼쪽
			for i in 4:  # 내닫기 칸 (순신 4칸)
				var pip := Vector2(48.0 + 56.0 * i, vp.y - 64.0)
				assert_float(c.distance_to(pip)).override_failure_message("dash pip %d %s %s" % [i, vp, big]).is_greater(30.0 + rr + 12.0)
				assert_float(sc.distance_to(pip)).override_failure_message("summon pip %d %s %s" % [i, vp, big]).is_greater(30.0 + sr + 12.0)


## 끊김 12-18: 단추 그림은 바뀔 때만 다시 그린다 — 숨은 단추는 한 번 지운 뒤 안 그리고, 번쩍이 끝난 틀에 한 번 더 그린다.
func test_button_redraws_only_on_change() -> void:
	var b: AllyCallButton = auto_free(AllyCallButton.new())
	add_child(b)
	var draws := [0]
	b.draw.connect(func() -> void: draws[0] += 1)
	b._process(0.016)  # 첫 틀: 모습이 정해짐 → 한 번
	await await_idle_frame()
	var first: int = draws[0]
	for i in 4:
		b._process(0.016)
		await await_idle_frame()
	assert_int(draws[0]).is_equal(first)  # 그대로면 안 그림
	b._flash = 0.03
	b._process(0.016)  # 번쩍 도는 중 → 그림
	await await_idle_frame()
	b._process(0.016)  # 번쩍 끝 (0) → 한 번 더
	await await_idle_frame()
	var after: int = draws[0]
	assert_int(after).is_greater(first)
	b._process(0.016)
	await await_idle_frame()
	assert_int(draws[0]).is_equal(after)


## 모바일: 터치가 마우스로도 에뮬레이션된다 (project.godot emulate_mouse_from_touch 기본 켬) — 그 마우스 쪽은 무시해 같은 누름이 두 번 들어오지 않는다.
func test_emulated_mouse_from_touch_is_ignored() -> void:
	var b: AllyCallButton = auto_free(AllyCallButton.new())
	add_child(b)
	b._press_index = 0  # 터치 누름이 정한 손가락
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	m.device = InputEvent.DEVICE_ID_EMULATION
	b._input(m)
	assert_int(b._press_index).is_equal(0)
