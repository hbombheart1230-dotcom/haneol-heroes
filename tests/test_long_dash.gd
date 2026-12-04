extends GdUnitTestSuite
## 긴 내닫기 (사용자 2026-12-01 "대쉬 원에 채우는 건 어때? … 그 대쉬가 길어진다", "내닫기 길어짐이 눈에 보이고 좋을 듯, 대신 확 티 나게"):
## 걸어서 고리가 다 차면 찬 노란 내닫기 칸 하나가 파란 칸(긴 내닫기)이 되고 (칸 수까지), 내닫을 때 파란 칸을 먼저 써서 1.7배 길게
## (피해 2배 유지, 부채꼴·휘청은 뺌).
## 벽·걸을 수 있는 곳 끝·이어 내닫기·백스텝·무적 시간과 맞물림, 게이지 띠 그리기.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0


func before_test() -> void:
	BossSim.reset_globals()
	DashStyleRunner.clock = func() -> float: return 100.0


func after_test() -> void:
	BossSim.reset_globals()


func _player(at := Vector2.ZERO) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = HERO
	add_child(p)
	p.set_physics_process(false)
	p.global_position = at
	return p


func _skill(p: Player, full: bool) -> DashAutoSkill:
	var s := DashAutoSkill.new()
	s.attach(p)
	if full:
		for i in 50:  # 0.83초 = 파란 칸 하나 (fill_time 0.7)
			s.walk.tick(DT, Vector2(380, 0), 380.0, false, p.dash.charges)
	return s


## 내닫기 하나를 compute_velocity로 끝까지 (걸음을 더해 간 거리).
func _dash_len(p: Player, dir: Vector2) -> float:
	var from := p.global_position
	assert_bool(p.request_dash(dir)).is_true()
	for i in 60:
		if not p.is_dashing():
			break
		p.global_position += p.compute_velocity(DT) * DT
	return from.distance_to(p.global_position)


func test_full_charge_makes_the_dash_longer_and_spends_at_start() -> void:
	var a := _player()
	var plain := _dash_len(a, Vector2.RIGHT)
	var b := _player(Vector2(0, 500))
	var s := _skill(b, true)
	var got := {"started": 0, "ended": 0, "spent": 0}
	s.walk.long_started.connect(func(_at: Vector2, _d: Vector2) -> void: got["started"] += 1)
	s.walk.long_ended.connect(func(_f: Vector2, _t: Vector2) -> void: got["ended"] += 1)
	s.walk.spent_full.connect(func() -> void: got["spent"] += 1)
	assert_bool(s.walk.full()).is_true()
	assert_bool(b.request_dash(Vector2.RIGHT)).is_true()
	assert_bool(s.walk.long_dash).is_true()
	assert_int(s.walk.stacks).is_equal(0)  # 시작에 하나 쓴다 (맞히지 못해도)
	assert_float(s.walk.mult()).is_equal_approx(2.0, 0.001)  # 그 내닫기의 내닫아 치기 피해 2배
	var from := b.global_position
	for i in 60:
		if not b.is_dashing():
			break
		b.global_position += b.compute_velocity(DT) * DT
	var long := from.distance_to(b.global_position)
	assert_float(long / plain).is_equal_approx(1.7, 0.05)
	assert_bool(s.walk.long_dash).is_false()  # 끝나면 꺼짐
	assert_float(s.walk.mult()).is_equal(1.0)
	assert_int(got["started"]).is_equal(1)
	assert_int(got["ended"]).is_equal(1)
	assert_int(got["spent"]).is_equal(1)


func test_not_full_is_a_plain_dash() -> void:
	var a := _player()
	var plain := _dash_len(a, Vector2.RIGHT)
	var b := _player(Vector2(0, 500))
	var s := _skill(b, false)
	assert_float(_dash_len(b, Vector2.RIGHT)).is_equal_approx(plain, 1.0)
	assert_bool(s.walk.long_dash).is_false()


## 무적 시간(피하기)은 그대로: 길어진 만큼 빨라질 뿐 내닫는 시간은 같다.
func test_long_dash_keeps_the_same_dash_time() -> void:
	var b := _player()
	_skill(b, true)
	b.request_dash(Vector2.RIGHT)
	assert_float(b._dash_time_left).is_equal_approx(b.dash_duration, 0.0001)


## 이어 내닫기: 긴 내닫기를 끊고 새로 내달으면 긴 것은 끝나고 (자국을 알림), 둘째는 보통 (기운이 비었으니).
func test_chained_dash_ends_the_long_one() -> void:
	var b := _player()
	var s := _skill(b, true)
	var ends := [0]
	s.walk.long_ended.connect(func(_f: Vector2, _t: Vector2) -> void: ends[0] += 1)
	b.request_dash(Vector2.RIGHT)
	b.global_position += b.compute_velocity(DT) * DT
	assert_bool(b.request_dash(Vector2.UP)).is_true()
	assert_int(ends[0]).is_equal(1)
	assert_bool(s.walk.long_dash).is_false()
	assert_float(b._dash_dk).is_equal_approx(1.0, 0.0001)


## 백스텝은 늘리지 않는다 (기운도 쓰지 않음).
func test_backstep_is_not_lengthened() -> void:
	var b := _player()
	var h := HERO.duplicate() as HeroData
	h.dash_dir = HERO.dash_dir.duplicate() as DashDirData
	h.dash_dir.backstep_enabled = true
	b.hero = h
	var s := _skill(b, true)
	b.dash_kind = DashDirection.Kind.BACK
	b._dash_dk = 0.5
	s._on_dash_started(Vector2.LEFT)
	assert_float(b._dash_dk).is_equal_approx(0.5, 0.0001)
	assert_bool(s.walk.full()).is_true()


## 벽·걸을 수 있는 곳 끝: 길어진 내닫기도 끝에서 멈추고 밖으로 나가지 않는다 (배 밖·구역 밖). 실제 _physics_process.
func test_long_dash_stops_at_the_walk_area_edge() -> void:
	var b := _player(Vector2(150, 150))
	b.walk_area = PackedVector2Array([Vector2(0, 0), Vector2(300, 0), Vector2(300, 300), Vector2(0, 300)])
	var s := _skill(b, true)
	b.request_dash(Vector2.RIGHT)
	assert_bool(s.walk.long_dash).is_true()
	for i in 40:
		b._physics_process(DT)
	assert_bool(WalkArea.contains(b.walk_area, b.global_position)).is_true()
	assert_float(b.global_position.x).is_less_equal(300.5)


## 쓰러짐·구역 넘기 reset: 기운과 긴 내닫기 표시를 모두 비운다.
func test_reset_clears_long_dash() -> void:
	var b := _player()
	var s := _skill(b, true)
	b.request_dash(Vector2.RIGHT)
	s.walk.reset()
	assert_bool(s.walk.long_dash).is_false()
	assert_float(s.walk.k).is_equal(0.0)


class Band extends Control:
	var w: WalkCharge

	func _draw() -> void:
		WalkBandDrawer.draw(self, Vector2(48, 600), 3, 3, 56.0, 20.0, w)


## 고리·파란 칸: 비었을 때·차는 중·파란 칸(반짝)·모두 파랑 그리기 오류 없이, 붉은색 아님 (적 예고 전용).
func test_gauge_band_draws_and_is_not_red() -> void:
	var c: Band = auto_free(Band.new())
	c.size = Vector2(720, 680)
	c.w = WalkCharge.new()
	add_child(c)
	for st in [[0.0, 0], [0.5, 0], [0.3, 2], [0.0, 3]]:
		c.w.k = st[0]
		c.w.stacks = st[1]
		c.w.since_full = 0.1
		c.queue_redraw()
		await get_tree().process_frame
	var d := WalkChargeData.get_default()
	for col: Color in [d.ring_fill, d.pip_blue, d.pip_glow, d.trail_gold, d.trail_ink]:
		assert_bool(col.r > 0.8 and col.g < 0.35 and col.b < 0.35).is_false()
	var hud := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_bool(hud.contains("WalkBandDrawer.draw(")).is_true()


## 파란 칸을 내닫기마다 하나씩: 다 쓰면 보통 내닫기.
func test_blue_pips_give_long_dashes_then_plain() -> void:
	var b := _player()
	var s := _skill(b, false)
	var n := b.dash.max_charges
	for i in 300:
		s.walk.tick(DT, Vector2(380, 0), 380.0, false, b.dash.charges)
	assert_int(s.walk.stacks).is_equal(n)  # 칸 수까지
	var longs := [0]
	s.walk.long_started.connect(func(_a: Vector2, _d: Vector2) -> void: longs[0] += 1)
	for i in n + 1:
		b.dash.charges = b.dash.max_charges
		b._since_dash_end = 99.0
		assert_bool(b.request_dash(Vector2.RIGHT)).is_true()
		for j in 30:
			if not b.is_dashing():
				break
			b.global_position += b.compute_velocity(DT) * DT
	assert_int(longs[0]).is_equal(n)
	assert_int(s.walk.stacks).is_equal(0)


## 백스텝(보통 내닫기)은 노란 칸부터: 파란 칸은 남는다. 칸이 모두 파랑일 때만 하나가 비고, 빈 것을 알린다 (사용자 2026-12-01).
func test_plain_dash_uses_yellow_first_and_all_blue_loses_one_visibly() -> void:
	var w := WalkCharge.new()
	var losses := [0]
	w.lost.connect(func() -> void: losses[0] += 1)
	w.stacks = 1
	w.tick(DT, Vector2.ZERO, 380.0, true, 2)  # 찬 칸 3 → 2 (노란 칸을 씀)
	assert_int(w.stacks).is_equal(1)
	assert_int(losses[0]).is_equal(0)
	w.stacks = 2
	w.tick(DT, Vector2.ZERO, 380.0, true, 1)  # 모두 파랑(2/2) → 1: 파란 칸 하나가 빈다
	assert_int(w.stacks).is_equal(1)
	assert_int(losses[0]).is_equal(1)
	assert_int(w.lost_at).is_equal(1)  # 빈 칸 자리 (찬 칸 1개 다음)
	assert_float(w.since_lost).is_equal(0.0)
	var c: Band = auto_free(Band.new())
	c.size = Vector2(720, 680)
	c.w = w
	add_child(c)
	await get_tree().process_frame  # 빠지는 모양 그리기 오류 없음
	w.tick(w.data.pip_lost + 0.01, Vector2.ZERO, 380.0, true, 1)
	assert_bool(w.since_lost >= w.data.pip_lost).is_true()


## 내닫아 친 대가(칸 하나 더)도 노란 칸부터: 칸이 모두 파랑이면 받지 않는다 — 긴 내닫기 한 번에 파란 칸 둘이 비지 않는다 (메인 결정 2026-12-01).
func test_strike_cost_spares_blue_pips() -> void:
	var b := _player()
	var s := _skill(b, false)
	var n := b.dash.max_charges
	for i in 300:
		s.walk.tick(DT, Vector2(380, 0), 380.0, false, b.dash.charges)
	s._reserve(b)
	assert_int(s.walk.stacks).is_equal(n)  # 모두 파랑
	assert_bool(b.request_dash(Vector2.RIGHT)).is_true()  # 긴 내닫기: 파란 칸 하나
	assert_int(b.dash.charges).is_equal(n - 1)
	assert_int(s.walk.stacks).is_equal(n - 1)
	b.dash_struck[1] = true  # 적을 맞혔다
	DashDirection.end(b)  # 대가: 남은 것이 파란 칸뿐 → 받지 않음
	assert_int(b.dash.charges).is_equal(n - 1)
	s.walk.tick(DT, Vector2.ZERO, 380.0, false, b.dash.charges)
	assert_int(s.walk.stacks).is_equal(n - 1)
	assert_float(s.walk.since_lost).is_greater(1.0)  # 빈 파란 칸 없음
	# 노란 칸이 있으면 대가는 노란 칸에서
	b.dash.charges = n
	s.walk.stacks = n - 1
	s._reserve(b)
	DashDirection.end(b)
	assert_int(b.dash.charges).is_equal(n - 1)
	s.walk.tick(DT, Vector2.ZERO, 380.0, false, b.dash.charges)
	assert_int(s.walk.stacks).is_equal(n - 1)
