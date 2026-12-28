extends GdUnitTestSuite
## 대장 디버프 기술 공용 틀 (12-23, BossDebuff): 한 번에 하나만, 끝나면 버팀, 빠져나올 길이 있고, 예고는 난이도로 줄지 않는다.

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const DT := 1.0 / 60.0

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)
	rig.player.move_speed = 380.0


func after_test() -> void:
	Rig.teardown()


func _chain() -> EnemyAttackData:
	for a: EnemyAttackData in WAKI.patterns:
		if a.debuff:
			return a
	return null


## 사슬이 영웅에게 걸린 대장 (친 직후처럼 경직).
func _caught(mode: int, at := Vector2(0, 460)) -> Enemy:
	rig.player.global_position = at
	var b := rig.boss(WAKI)
	b.difficulty_mode = mode
	var d := _chain()
	b.attack.data = d
	b.attack.aim_dir = Vector2.DOWN
	b.attack.state = EnemyAttack.State.RECOVER
	b.attack._timer = d.recovery
	b.attack._cooldown = d.follow_gap
	EnemyActions.control(b, d, rig.player)
	return b


func _step(b: Enemy) -> void:
	rig.now += DT
	BossDebuff.tick(b)
	rig.player.global_position += rig.player.compute_velocity(DT) * DT


func _hold(b: Enemy, walk := Vector2.ZERO) -> float:
	var t := 0.0
	rig.player.move_input = walk
	while BossDebuff.of(b) and t < 5.0:
		_step(b)
		t += DT
	return t


## 글이 "내달려 끊어라"이니 걸리는 순간 내닫기 한 칸은 늘 있다 (메인 12-28). 남은 칸은 건드리지 않는다.
func test_chain_always_leaves_one_dash() -> void:
	for have: Array in [[0, 1], [2, 2]]:
		rig.player.dash.charges = have[0]
		var b := _caught(0)
		assert_int(rig.player.dash.charges).is_equal(have[1])
		BossDebuff.clear(b)
		b.free()


func test_chain_drags_as_far_as_the_data_says() -> void:
	for row: Array in [[0, 0.9, 200.0], [1, 1.3, 340.0]]:
		var b := _caught(row[0])
		assert_bool(BossDebuff.held(rig.player)).is_true()
		var t := _hold(b)
		assert_float(t).is_equal_approx(row[1], 0.06)
		assert_float(460.0 - rig.player.global_position.y).is_equal_approx(row[2], 16.0)
		assert_bool(BossDebuff.held(rig.player)).is_false()
		assert_bool(b.is_stunned()).is_false()  # 끝까지 끌림: 대장은 멀쩡, 이어 벤다
		assert_vector(rig.player.hinder.drift()).is_equal(Vector2.ZERO)
		b.free()
		rig.player.cc_guard = CcGuard.new()


func test_walking_away_is_dragged_less() -> void:
	var b := _caught(0)
	_hold(b, Vector2.DOWN)
	var kept := rig.player.global_position.y
	assert_float(kept).is_greater(460.0 - 90.0)  # 가만히 있으면 200 끌린다
	assert_float(kept).is_less(470.0)  # 걸어서는 못 달아난다


func test_one_dash_breaks_it_and_the_boss_reels() -> void:
	var b := _caught(0)
	for i in 12:
		_step(b)
	rig.player._dash_time_left = 0.1
	_step(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
	assert_float(b._stun_left).is_equal_approx(_chain().debuff.break_reel, 0.05)
	assert_bool(b.attack.is_chaining()).is_false()  # 이어지는 베기 없음
	rig.player._dash_time_left = 0.0


func test_only_one_debuff_at_a_time_and_guard_after() -> void:
	var b := _caught(0)
	var other := rig.boss(WAKI)
	assert_bool(BossDebuff.land(other, _chain(), rig.player)).is_false()
	assert_object(BossDebuff.of(other)).is_null()
	_hold(b)
	assert_bool(rig.player.cc_guard.active()).is_true()  # 끝나도 버팀이 남아 다른 적이 이어 못 건다
	assert_bool(BossDebuff.land(other, _chain(), rig.player)).is_false()


## 끄는 동안 대장은 새 수를 시작하지 않고, 지옥만 정해진 초 앞서 정해진 수의 예고가 열린다.
func test_boss_waits_while_dragging_and_only_hell_overlaps() -> void:
	var d := _chain().debuff
	for mode in 3:
		var b := _caught(mode)
		var over := BossDebuffData.at(d.overlap, mode)
		assert_float(b.attack._timer).is_equal_approx(BossDebuffData.at(d.seconds, mode) - over, 0.01)
		assert_bool(over > 0.0).is_equal(mode == 2)
		_free(b)


func _free(b: Enemy) -> void:
	BossDebuff.clear(b)
	b.free()
	rig.player.cc_guard = CcGuard.new()


## 난이도 입히기: 지옥만 이어치기가 정해진 수로 바뀌고 (예고 0.9초 이상), 띠 길이·폭은 자료대로, 원본은 그대로.
func test_fit_puts_the_hell_move_and_the_band() -> void:
	assert_str(BossDebuff.fit(WAKI, 1).patterns[1].follow_up.resource_name).is_equal("chain_cut1")
	var hell := BossDebuff.fit(WAKI, 2)
	assert_str(hell.patterns[1].follow_up.resource_name).is_equal("chain_cut_hell")
	assert_float(hell.patterns[1].follow_up.windup).is_greater_equal(0.9)
	assert_object(hell.phases[0].patterns[1]).is_same(hell.patterns[1])
	assert_str(WAKI.patterns[1].follow_up.resource_name).is_equal("chain_cut1")
	var a := EnemyAttackData.new()
	a.length = 400.0
	a.trigger_range = 380.0
	a.debuff = BossDebuffData.new()
	a.debuff.length = PackedFloat32Array([480.0, 700.0])
	a.debuff.width = PackedFloat32Array([150.0, 190.0])
	var c := BossDebuff.fit_attack(a, 2)
	assert_float(c.length).is_equal(700.0)
	assert_float(c.trigger_range).is_equal_approx(665.0, 0.1)
	assert_float(c.width).is_equal(190.0)
	var plain := load("res://data/enemies/boss_general.tres") as EnemyData
	assert_object(BossDebuff.fit(plain, 2)).is_same(plain)  # 디버프가 없으면 그대로


## 겹치지 않는 규칙: 붙든 동안 부하는 새로 덤비지도 쏘지도 않고, 대장은 큰 수·디버프를 미룬다. 풀리면 다시.
func test_nothing_else_starts_while_the_hero_is_held() -> void:
	var b := _caught(0)
	var foe: Enemy = rig.sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(200, 300))
	foe.set_physics_process(false)
	assert_bool(BossHush.holds(foe)).is_true()
	assert_bool(BossFairGate.fire_held(foe)).is_true()
	assert_bool(BossDebuff.defers(b)).is_true()  # 지금 공격이 디버프
	_hold(b)
	assert_bool(BossDebuff.quiet(b)).is_false()
	b.attack.state = EnemyAttack.State.READY
	assert_bool(BossDebuff.defers(b)).is_false()


## 코앞이라 사슬 대신 다른 수로: 이름 있는 기술과 이름 없는 기술이 섞여도 (열쇠가 글 ↔ 자료) 오류 없이, 방금 친 것이 아닌 쪽으로.
func test_too_near_swap_mixes_named_and_unnamed_moves() -> void:
	rig.player.global_position = Vector2(0, 60)
	var b := rig.boss(WAKI)
	var a := b.attack
	var plain := EnemyAttackData.new()
	var named := EnemyAttackData.new()
	named.move_name = "딴 수"
	named.kind = plain.kind
	for last: EnemyAttackData in [plain, named]:
		a.patterns = [plain, named, _chain()]
		a.data = _chain()
		a.last_struck = last
		a.last_kind = BossPatternPicker.shape_of(last)
		assert_bool(BossDebuff._swap_near(b, a)).is_true()
		assert_object(a.data).is_same(named if last == plain else plain)


## 필살이 걸린 동안 디버프는 시작하지 않고 다른 수로 바뀐다 (대장이 멈춰 서지 않게).
func test_no_debuff_during_the_finisher() -> void:
	var b := rig.boss(WAKI)
	b.attack.data = _chain()
	b.attack.last_kind = -1
	var bb := BossBigBeat.attach(b, WAKI.boss_feel.big_beat)
	bb.state = BossBigBeat.State.RUN
	assert_bool(BossDebuff.defers(b)).is_true()
	assert_object(b.attack.data.debuff).is_null()


func _swallow() -> EnemyAttackData:
	var a := _chain().duplicate() as EnemyAttackData
	a.follow_up = null
	a.debuff = BossDebuffData.new()
	a.debuff.kind = BossDebuffData.Kind.SWALLOW
	a.debuff.seconds = PackedFloat32Array([0.8, 1.2, 1.4])
	return a


func _swallowed(taps: int) -> Array:
	rig.player.global_position = Vector2(0, 300)
	rig.player.move_input = Vector2.DOWN
	var b := rig.boss(WAKI)
	b.attack.data = _swallow()
	b.attack.state = EnemyAttack.State.RECOVER
	b.attack._timer = 1.0
	EnemyActions.control(b, b.attack.data, rig.player)
	var t := 0.0
	var hp := rig.player.health.current
	while BossDebuff.of(b) and t < 5.0:
		if taps > 0 and int(t * 60.0) % 6 == 0:
			taps -= 1
			assert_bool(rig.player.request_dash(Vector2.DOWN)).is_false()  # 뱃속: 내닫기는 안 나간다
			rig.player.hinder.struggle()
		_step(b)
		assert_bool(rig.player.is_invulnerable()).is_true()
		rig.player.apply_hit(50)
		t += DT
	assert_int(rig.player.health.current).is_equal(hp)
	return [b, t]


func test_swallow_locks_the_hands_but_never_hurts_and_taps_shorten_it() -> void:
	var slow := _swallowed(0)
	assert_float(slow[1]).is_equal_approx(0.8, 0.05)
	var from := rig.player.global_position
	assert_bool(rig.player.hinder.locked()).is_false()
	for i in 40:
		rig.player.global_position += rig.player.compute_velocity(DT) * DT
	assert_float(rig.player.global_position.y - from.y).is_greater(200.0)  # 뱉어 날아감
	_free(slow[0])
	rig.player.hinder.reset()
	var fast := _swallowed(20)
	assert_float(fast[1]).is_equal_approx(0.4, 0.05)  # 아무리 두드려도 가장 짧게


## 혀에 말려 드는 시간(gulp)을 늘려도 (30) 갇히는 시간은 그대로이고, 두드림은 걸린 바로 그 순간부터 먹는다.
func test_longer_gulp_keeps_the_answer_window() -> void:
	assert_float(BossDebuffData.new().gulp).is_less(BossDebuffData.new().least)  # 가장 빨리 뱉어도 입에는 들어간 뒤
	for g: float in [0.16, 0.25]:
		rig.player.global_position = Vector2(0, 300)
		var b := rig.boss(WAKI)
		b.attack.data = _swallow()
		b.attack.data.debuff.gulp = g
		b.attack.state = EnemyAttack.State.RECOVER
		b.attack._timer = 1.0
		EnemyActions.control(b, b.attack.data, rig.player)
		assert_bool(rig.player.hinder.struggle()).is_true()  # 걸린 틀의 첫 두드림
		var run := BossDebuff.of(b) as BossSwallow
		var left := run.until - EnemyAttack.now_sec()
		assert_float(left).is_equal_approx(0.8, 0.02)
		_step(b)
		assert_float(run.until - EnemyAttack.now_sec()).is_less(left - run.d.tap_cut + 0.01)
		BossDebuff.clear(b)
		_free(b)
		rig.player.hinder.reset()
		rig.player.cc_guard = CcGuard.new()


func test_wet_floor_slides_but_does_not_slow() -> void:
	var p := rig.player
	p.global_position = Vector2(0, 100)
	var b := rig.boss(WAKI)
	var d := BossDebuffData.new()
	d.kind = BossDebuffData.Kind.WET
	d.seconds = PackedFloat32Array([3.0])
	var f := SlipField.lay(b, d, Vector2.ZERO, Vector2.DOWN, 480.0, 150.0)
	f.set_physics_process(false)
	p.move_input = Vector2.DOWN
	for i in 40:
		f._physics_process(DT)
		p.global_position += p.compute_velocity(DT) * DT
	assert_float(p.walk_velocity().length()).is_equal_approx(p.move_speed, 1.0)  # 느려지지 않는다
	p.move_input = Vector2.ZERO
	var from := p.global_position.y
	for i in 60:
		f._physics_process(DT)
		p.global_position += p.compute_velocity(DT) * DT
	assert_float(p.global_position.y - from).is_between(45.0, 75.0)
	assert_bool(f.covers(Vector2(90, 100))).is_false()
	p.global_position = Vector2(200, 100)
	for i in 8:
		f._physics_process(DT)
		p.compute_velocity(DT)
	assert_bool(p.hinder.slipping()).is_false()  # 나오면 바로 끝
	f.free()


func test_dead_boss_lets_go() -> void:
	var b := _caught(1)
	b.health.current = 0
	_step(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_bool(BossDebuff.held(rig.player)).is_false()


func test_data_keeps_the_rules() -> void:
	var a := _chain()
	assert_float(a.windup).is_greater_equal(0.9)
	assert_float(BossDebuffData.at(a.debuff.seconds, 0)).is_less_equal(1.0)  # 보통은 1초 안팎
	assert_str(a.debuff.word).is_not_empty()
	assert_object(WAKI.boss_feel.frenzy_pull.debuff).is_not_null()


## 오이당 혀로 삼키기: 보통 1초 안, 지옥만 뱉은 뒤 크게 뛰어내림 (예고 1.3초), 모든 단계에 같은 수.
func test_oidang_swallow_data() -> void:
	var d := load("res://data/enemies/cc_frog.tres") as EnemyData
	var a: EnemyAttackData = d.patterns.filter(func(x: EnemyAttackData) -> bool: return x.debuff != null)[0]
	assert_int(a.debuff.kind).is_equal(BossDebuffData.Kind.SWALLOW)
	assert_float(BossDebuffData.at(a.debuff.seconds, 0)).is_less_equal(1.0)
	assert_float(a.windup).is_greater_equal(0.9)
	assert_str(a.debuff.word).is_equal("두드려라!")
	assert_object(a.follow_up).is_null()
	var hell: EnemyAttackData = BossDebuff.fit(d, 2).patterns[d.patterns.find(a)]
	assert_bool(hell.follow_up.leap).is_true()
	assert_float(hell.follow_up.windup).is_greater_equal(1.3)
	assert_object(BossDebuff.fit(d, 1).patterns[d.patterns.find(a)].follow_up).is_null()


## 뱉은 뒤 이어지는 수가 없으면 대장은 빈틈을 보인다.
func test_spit_leaves_an_opening() -> void:
	var got := _swallowed(0)
	assert_float((got[0] as Enemy).attack.hold_left).is_equal_approx(1.2, 0.05)
	_free(got[0])


## 삼킨 동안 몸 그림 값이 늘 멀쩡하다 (안 두드리면 NaN이 되어 대장이 사라지던 것).
func test_belly_pose_is_finite() -> void:
	var b := rig.boss(WAKI)
	for last: float in [-INF, rig.now, rig.now - 0.1]:
		b.set_meta(BossSwallow.BODY, [rig.now - 0.2, last])
		assert_bool(BossSwallow.body(b).is_finite()).is_true()
		assert_float(BossSwallow.body(b).y).is_between(1.0, 1.3)
	b.remove_meta(BossSwallow.BODY)


## 뱉은 뒤 빈틈은 건 공격으로 정한다: 뱉는 순간 공격이 이미 다음 수로 바뀌어 있어도 (검토 12-23).
func test_opening_is_decided_by_the_swallow_itself() -> void:
	for chained: bool in [false, true]:
		rig.player.global_position = Vector2(0, 300)
		var b := rig.boss(WAKI)
		var a := _swallow()
		a.follow_up = WAKI.patterns[0] if chained else null
		b.attack.data = a
		b.attack.state = EnemyAttack.State.RECOVER
		EnemyActions.control(b, a, rig.player)
		b.attack.data = WAKI.patterns[0]  # 부채바람: 제 이어치기가 있다
		BossDebuff.clear(b)
		assert_bool(b.attack.hold_left > 1.0).override_failure_message(str(chained)).is_equal(not chained)
		_free(b)
		rig.player.hinder.reset()


## 화면 두드림: 어느 손가락이든 누를 때마다 한 번, 반격·내닫기 연계가 열려 있어도 먹힌다 (검토 12-23).
func test_every_finger_press_counts_once() -> void:
	var tc: TouchController = auto_free(TouchController.new())
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = rig.player
	tc.skill_caster = c
	var h := rig.player.hinder
	h.lock(Vector2.ZERO, 0.06)
	var n := h.struggles
	assert_bool(tc._on_down(0, Vector2(200, 900), 1.0)).is_true()
	assert_bool(tc._on_down(1, Vector2(500, 900), 1.1)).is_true()  # 엄지를 댄 채 다른 손가락으로
	assert_int(h.struggles - n).is_equal(2)
	assert_int(SkillGesture.link_slot(c)).is_equal(SkillCaster.Slot.NONE)
	h.unlock()


## 지옥: 겹친 베기가 예고 중일 때 사슬을 끊으면 그 베기도 안 나온다.
func test_breaking_free_stops_the_overlapping_cut() -> void:
	var b := _caught(2)
	b.attack.set_patterns(WAKI.patterns)
	b.attack.data = _chain().debuff.hell_follow
	b.attack.state = EnemyAttack.State.WINDUP
	EnemyAttack.active_windups = 1
	b.attack._timer = 0.5
	rig.player._dash_time_left = 0.1
	_step(b)
	rig.player._dash_time_left = 0.0
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
	assert_object(b.attack.data).is_not_same(_chain().debuff.hell_follow)
	assert_float(b._stun_left).is_greater(1.0)


## 내닫거나 날아가던 중에 삼켜지면 거기서 끝난다: 뱉은 뒤 남은 내닫기·날기가 이어지지 않는다 (검토 12-23).
func test_swallow_cuts_a_dash_and_a_knock() -> void:
	var p := rig.player
	for how in 2:
		p.hinder.reset()
		if how == 0:
			assert_bool(p.request_dash(Vector2.RIGHT)).is_true()
		else:
			p.knock.start(HeroKnockData.Knock.FLY, Vector2.LEFT, HeroKnockData.new())
		var b := rig.boss(WAKI)
		var d := _swallow().debuff
		BossSwallow.new().start(b, d, p, 0.8)
		assert_bool(p.is_dashing()).is_false()
		assert_bool(p.knock.active()).is_false()
		assert_bool(p.hinder.locked()).is_true()
		p.hinder.unlock()
		p.move_input = Vector2.ZERO
		assert_float(p.compute_velocity(DT).length()).is_less(1.0)  # 이어 달리지 않는다
		b.free()
