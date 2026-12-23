extends "res://tests/pilsal_window_rig.gd"
## 이만주 필살 답 '제 덫에 걸리게' (12-23): 늘 되는 자리가 있고, 덫을 사이에 두고 서 있을 때만 걸리고, 지나가다가는 안 걸린다.

const LIMANJU := preload("res://data/enemies/four_garrisons_chief.tres")
const D := preload("res://data/combat/limanju_trap.tres")
const VIEW := Rect2(-240, -330, 480, 620)
const SLOWEST := 342.0  # 광개토


func _space(boss: Vector2) -> PilsalPushPlan.Space:
	var s := PilsalPushPlan.Space.new()
	s.boss = boss
	s.boss_r = 46.0
	return s


func test_frame_uses_the_trap() -> void:
	var f := LIMANJU.boss_feel.frame
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.TRAP)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_float(f.check_time).is_equal(0.0)
	assert_str(f.pilsal_answer.hint).is_equal("덫을 사이에 두고 서라")


func test_blocks_only_when_the_trap_is_between_and_close() -> void:
	var at := Vector2(200, 0)
	assert_bool(HuntTrapPlan.blocks(Vector2.ZERO, Vector2(300, 0), at, D)).is_true()
	assert_bool(HuntTrapPlan.blocks(Vector2.ZERO, Vector2(120, 0), at, D)).is_false()  # 덫 앞
	assert_bool(HuntTrapPlan.blocks(Vector2.ZERO, Vector2(560, 0), at, D)).is_false()  # 너무 멀면 뛰어넘음
	assert_bool(HuntTrapPlan.blocks(Vector2.ZERO, Vector2(250, 180), at, D)).is_false()  # 길 밖
	assert_bool(HuntTrapPlan.blocks(Vector2.ZERO, Vector2(-300, 0), at, D)).is_false()
	assert_bool(HuntTrapPlan.blocks(Vector2.ZERO, HuntTrapPlan.stand_at(Vector2.ZERO, at, D), at, D)).is_true()


## 어디서 시작해도: 덫 셋, 서로 떨어지고, 처음부터 끼지 않고, 가장 느린 영웅도 첫 노림 안에 설 수 있다.
func test_there_is_always_a_reachable_trap() -> void:
	var far := 0.0
	for boss: Vector2 in [Vector2(0, -150), Vector2(150, -60), Vector2(-170, 120), Vector2(0, 0), Vector2(60, 200), Vector2(-200, -250)]:
		for deg in range(0, 360, 45):
			var hero := (boss + Vector2.from_angle(deg_to_rad(deg)) * 110.0).clamp(VIEW.position, VIEW.end)
			var why := "%s %d" % [boss, deg]
			var s := _space(boss)
			var home := HuntTrapPlan.perch(boss, hero, PackedVector2Array(), D, VIEW, s)
			assert_float(home.distance_to(hero)).override_failure_message(why).is_greater(200.0)
			var traps := HuntTrapPlan.place(home, hero, 3, D, VIEW, s)
			assert_int(traps.size()).override_failure_message(why).is_greater_equal(2)
			var near := INF
			for i in traps.size():
				assert_bool(HuntTrapPlan.blocks(home, hero, traps[i], D)).override_failure_message(why).is_false()
				assert_float(traps[i].distance_to(hero)).override_failure_message(why).is_greater_equal(D.hero_gap)
				for j in i:
					assert_float(traps[i].distance_to(traps[j])).override_failure_message(why).is_greater_equal(D.apart)
				near = minf(near, HuntTrapPlan.walk(home, hero, traps[i], D, VIEW, s))
			assert_float(near).override_failure_message(why).is_less_equal(D.walk_max)
			far = maxf(far, near)
			assert_float(0.6 + near / SLOWEST + D.stand).override_failure_message(why).is_less(D.first_aim[2])
			var again := HuntTrapPlan.perch(hero + Vector2(40, 0), hero, traps, D, VIEW, s)  # 헛디딘 뒤에도
			var next := INF
			for t in traps:
				next = minf(next, HuntTrapPlan.walk(again, hero, t, D, VIEW, s))
			assert_float(next).override_failure_message("다음 " + why).is_less_equal(D.walk_max)
	print("[trap] 가장 먼 첫 자리 %.0f px" % far)


func _until(b: Enemy, step: int, most: int = 600) -> void:
	for i in most:
		var a := PilsalTrapAnswer.of(b)
		if a == null or a.step == step:
			return
		_step(b)


func test_standing_behind_a_trap_breaks_him() -> void:
	var b := _open(LIMANJU)
	var a := PilsalTrapAnswer.of(b)
	assert_object(a).is_not_null()
	_until(b, PilsalTrapAnswer.Step.AIM)
	player.global_position = a.stand_spot(player.global_position)
	for i in 400:
		if b.has_meta(BossFrame.GROGGY):
			break
		_step(b)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_int(int(b.get_meta(BossPilsalAnswer.OK, 0))).is_equal(1)
	assert_float(b.global_position.distance_to(player.global_position)).is_less(260.0)  # 영웅 앞에서 고꾸라진다
	assert_bool(b.has_meta(PilsalHop.LIFT)).is_false()
	_drop()


## 셋을 다 놓치면 마지막 타가 반드시 맞는 필살로 넘어간다 (멍하니 기다리지 않는다).
func test_three_misses_lead_to_the_last_leap() -> void:
	var b := _open(LIMANJU)
	var a := PilsalTrapAnswer.of(b)
	var t := 0
	while PilsalTrapAnswer.of(b) and t < 1200:
		player.global_position = b.global_position + (Vector2(0, 90) if a.hid < 0 else Vector2(0, -90))  # 붙어 있는 영웅
		_step(b)
		t += 1
	assert_int(a.tries).is_equal(D.leaps)
	assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_true()
	assert_float(b.attack.hold_left).is_less(0.6)
	assert_float(t * DT).is_less_equal(PilsalTrapAnswer.longest(D, 0) + 0.1)
	_drop()


func test_passing_behind_does_not_count_and_stepping_hurts_a_little() -> void:
	var b := _open(LIMANJU)
	var a := PilsalTrapAnswer.of(b)
	_until(b, PilsalTrapAnswer.Step.AIM)
	while now < a.leap_at - 0.2:
		_step(b)
	player.global_position = a.stand_spot(player.global_position)
	_step(b, 6)  # 0.1초만 지나감
	assert_int(a.caught).is_equal(-1)
	var hp := player.health.current
	player.global_position = a.live()[0]
	_step(b)
	var lost := hp - player.health.current
	assert_float(float(lost) / player.health.max).is_between(0.02, 0.08)
	assert_bool(a.open(0) and a.open(1) and a.traps.size() == 3 and a.open(2)).is_false()  # 밟힌 덫은 잠깐 닫힌다
	_drop()


func test_hard_has_a_fake_and_hell_leaps_again() -> void:
	assert_int(D.fakes[0]).is_equal(0)
	assert_int(D.fakes[1]).is_greater(0)
	assert_float(D.again[2]).is_greater(D.lock)  # 비켜설 틈
	assert_float(PilsalTrapAnswer.longest(D, 0)).is_less(12.0)
