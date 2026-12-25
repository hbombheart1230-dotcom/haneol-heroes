extends GdUnitTestSuite
## 근접 졸병의 둘레 자리 (RingSlots, 사용자 12-25 "규칙없이 다 달려들어서"): 저마다 다른 각도 자리로 뛰어와 돌고, 안쪽이 비면
## 가장 가까운 하나가 들어온다.

const HERO := Vector2(1000, 1000)


func before_test() -> void:
	AttackTokens.clear()


func after_test() -> void:
	AttackTokens.clear()


func _ai(level: int = 0) -> EnemyAIData:
	var ai := EnemyAIData.new()
	ai.max_melee_tokens = 2
	ai.token_return_level = 0
	ai.rest_ring_level = level
	return ai


func _brain(ai: EnemyAIData, id: int, at: Vector2, beh: EnemyBehaviourData = null) -> EnemyBrain:
	var b := EnemyBrain.new(ai, beh, id, true)
	b.me = at
	return b


## 한 걸음: 두뇌에게 묻고 초당 speed로 dt만큼 옮긴다.
func _step(b: EnemyBrain, now: float, hero: Vector2 = HERO, speed: float = 140.0, dt: float = 1.0 / 60.0) -> Vector2:
	b.look(hero, now)
	var to := hero - b.me
	var v := b.steer(to.normalized(), to.length())
	b.me += v * b.speed_k * speed * dt
	return v


func _resting(ai: EnemyAIData, id: int, at: Vector2, beh: EnemyBehaviourData = null) -> EnemyBrain:
	var b := _brain(ai, id, at, beh)
	b.ready_in = 2.0
	return b


## 같은 데서 나온 둘이 나란히 붙어 오지 않는다: 1초 안에 몸 하나 넘게 벌어진다 (진짜 적의 걸음, EnemySteer).
func test_two_from_the_same_spot_come_apart_on_the_way() -> void:
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	hero.global_position = HERO
	var pair: Array[Enemy] = []
	for i in 2:
		var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
		e.data = load("res://data/enemies/chaser.tres")
		e.ai_seed = 10 + i
		add_child(auto_free(e))
		e.target = hero
		e.global_position = HERO + Vector2(480, 12 * i)
		e.brain.ready_in = 2.0
		pair.append(e)
	for t in 60:
		for e in pair:
			e.brain.hit_age = INF
			EnemySteer.sense(e)
			e.brain.look(HERO, t / 60.0)
		for e in pair:
			e.global_position += EnemySteer.chase(e, pair) / 60.0
	assert_bool(pair[0].brain.on_ring and pair[1].brain.on_ring).is_true()
	assert_float(pair[0].global_position.distance_to(pair[1].global_position)).is_greater(pair[0].body_radius * 2.0 + 8.0)


## 한쪽에서 몰려온 열이 저마다 다른 자리에 벌려 선다.
func test_a_pack_from_one_side_spreads_out() -> void:
	var ai := _ai()
	var all: Array[EnemyBrain] = []
	for i in 10:
		all.append(_resting(ai, i, HERO + Vector2(480 + 12 * (i % 3), 14 * i - 60)))
	for t in 420:
		for b in all:
			_step(b, t / 60.0)
	var used := {}
	for b in all:
		used[RingSlots.of(b.id)] = true
		assert_bool(b.on_ring).is_true()
		for o in all:
			if o != b:
				assert_float(o.me.distance_to(b.me)).is_greater(60.0)
	assert_int(used.size()).is_equal(10)  # 같은 자리에 둘이 없다
	assert_bool(used.has(-1)).is_false()


func test_it_takes_a_slot_on_its_own_side_and_runs_there() -> void:
	var ai := _ai()
	var b := _resting(ai, 3, HERO + Vector2(0, -560))
	var v := _step(b, 0.0)
	assert_float(v.length()).is_equal_approx(1.0, 0.01)  # 걷지 않고 뛴다
	assert_float(b.speed_k).is_equal(1.0)
	var side := RingSlots.angle(RingSlots.of(3), ai, 0.0)
	assert_float(absf(angle_difference(side, -PI / 2.0))).is_less(TAU / ai.slot_counts[0])


func test_it_keeps_walking_slowly_around_once_there() -> void:
	var ai := _ai()
	var b := _resting(ai, 1, HERO + Vector2(400, 0))
	for t in 300:
		_step(b, t / 60.0)
	var from := b.me
	for t in 60:
		_step(b, 5.0 + t / 60.0)
	assert_float(b.me.distance_to(from)).is_between(ai.slot_walk * 0.7, ai.slot_walk * 1.3)
	assert_float(b.me.distance_to(HERO)).is_between(ai.hold_radius - 25.0, ai.hold_radius + 25.0)


## 건너편 자리로는 영웅을 가로지르지 않고 둘레로 돈다.
func test_it_goes_around_the_hero_not_through() -> void:
	var ai := _ai()
	var me := HERO + Vector2(200, 0)
	var low := INF
	for t in 400:
		me += RingSlots.walk(5, ai, 0.0, HERO, me) * 140.0 / 60.0  # 5번 = 왼쪽
		low = minf(low, me.distance_to(HERO))
	assert_float(low).is_greater(150.0)
	assert_float(me.distance_to(RingSlots.point(5, ai, 0.0, HERO))).is_less(15.0)


func test_when_the_inside_empties_the_nearest_ready_one_goes_in() -> void:
	var ai := _ai()
	ai.max_melee_tokens = 1
	var front := _brain(ai, 1, HERO + Vector2(0, 100))
	var far := _brain(ai, 2, HERO + Vector2(230, 0))
	var near := _brain(ai, 3, HERO + Vector2(-190, 0))
	for b: EnemyBrain in [front, far, near]:
		_step(b, 0.0)
	assert_bool(AttackTokens.has(1)).is_true()
	assert_bool(far.on_ring and near.on_ring).is_true()
	front.forget()  # 안쪽이 비었다: 먼저 물은 쪽이 아니라 가까운 쪽
	_step(far, 0.02)
	_step(near, 0.02)
	assert_bool(AttackTokens.has(2)).is_false()
	assert_bool(AttackTokens.has(3)).is_true()


func test_two_do_not_go_in_from_the_same_side() -> void:
	var ai := _ai()
	var a := _brain(ai, 1, HERO + Vector2(150, 0))
	var b := _brain(ai, 2, HERO + Vector2(160, 40))
	var c := _brain(ai, 3, HERO + Vector2(-160, 0))
	for x: EnemyBrain in [a, b, c]:
		_step(x, 0.0)
	assert_bool(AttackTokens.has(1)).is_true()
	assert_bool(AttackTokens.has(2)).is_false()
	assert_bool(AttackTokens.has(3)).is_true()
	assert_int(RingSlots.of(1)).is_equal(-1)  # 들어간 적은 둘레 자리를 내준다


func test_slots_follow_a_dash_late_and_not_all_at_once() -> void:
	var ai := _ai()
	var gone: Array[float] = []
	for i in 5:
		var b := _resting(ai, i, HERO + Vector2(300, 0))
		b.look(HERO, 0.0)
		b.look(HERO + Vector2(0, 200), 0.1)
		gone.append(b.seen.y - HERO.y)
	assert_float(gone.max()).is_less(130.0)
	assert_float(gone.min()).is_greater(20.0)
	assert_float(gone[0] - gone[4]).is_greater(15.0)


func test_slots_outside_the_walkable_ground_are_not_taken() -> void:
	var ai := _ai()
	var ground := PackedVector2Array([Vector2(960, 0), Vector2(2000, 0), Vector2(2000, 2000), Vector2(960, 2000)])
	for i in 12:
		var slot := RingSlots.take(i, ai, 0.0, HERO, HERO + Vector2(-30, 10 * i), ground)
		assert_float(RingSlots.point(slot, ai, 0.0, HERO).x).is_greater(960.0)


func test_just_hit_one_stays_in_the_combo() -> void:
	var ai := _ai()
	var b := _resting(ai, 1, HERO + Vector2(-80, 0))
	b.hit_age = 0.2
	assert_vector(_step(b, 0.0)).is_equal(Vector2.RIGHT)
	b.hit_age = ai.rest_hit_stay + 0.1
	assert_float(_step(b, 0.1).x).is_less(0.0)


func test_the_dead_give_back_slot_and_token() -> void:
	var ai := _ai()
	var b := _resting(ai, 1, HERO + Vector2(300, 0))
	_step(b, 0.0)
	assert_int(RingSlots.of(1)).is_not_equal(-1)
	b.forget()
	assert_int(RingSlots.of(1)).is_equal(-1)


func test_off_level_keeps_the_old_walk_in() -> void:
	for level in [-1, 1]:  # 끔 / 어려움부터인데 지금 보통
		var b := _resting(_ai(level), 1, HERO + Vector2(-60, 0))
		assert_vector(b.steer(Vector2.RIGHT, 60.0)).is_equal(Vector2.RIGHT)


func test_swarmers_hoppers_ambushers_and_commanders_keep_their_own_moves() -> void:
	var swarm := EnemyBehaviourData.new()
	swarm.uses_token = false
	var hop := EnemyBehaviourData.new()
	hop.style = EnemyBehaviourData.Style.HOP
	var hide := EnemyBehaviourData.new()
	hide.style = EnemyBehaviourData.Style.AMBUSH
	for beh: EnemyBehaviourData in [swarm, hop, hide, null]:
		var b := _resting(_ai(), 1, HERO + Vector2(-60, 0), beh)
		b.grunt = beh != null
		assert_vector(b.steer(Vector2.RIGHT, 60.0)).is_equal(Vector2.RIGHT)
		assert_bool(b.on_ring).is_false()


func test_default_data_is_on_from_normal_and_stays_on_the_phone() -> void:
	var ai: EnemyAIData = load("res://data/enemies/enemy_ai.tres")
	assert_bool(EnemyAIData.on(ai.rest_ring_level, 0)).is_true()
	assert_float(ai.hold_radius + ai.slot_row_gap).is_less(300.0)  # 두 줄은 세로 폰 반너비 330 안
	assert_float(ai.hold_radius).is_less(ai.engage_radius)  # 첫 줄에서 바로 들어갈 수 있다
	assert_float(TAU * ai.hold_radius / ai.slot_counts[0]).is_greater(ai.ring_gap)  # 자리끼리 밀어내지 않는다


func test_overlap_counts_starts_within_a_second() -> void:
	var at: Array[float] = [0.0, 0.1, 0.9, 5.0]
	var o := CrowdTally.overlap(at)
	assert_float(o[0]).is_equal_approx(3.0 / 4.0, 0.001)
	assert_float(o[1]).is_equal_approx(1.0 / 4.0, 0.001)
	assert_float(o[2]).is_equal_approx(1.0 / 4.0, 0.001)
