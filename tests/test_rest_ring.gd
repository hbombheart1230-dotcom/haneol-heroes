extends GdUnitTestSuite
## 쉬는 근접 적도 둘레 고리에서 (EnemyAIData.rest_ring_level, 사용자 12-25 "규칙없이 다 달려들어서"): 영웅에게 붙어 서 있지 않고
## 천천히 비스듬히 빠져 돌다가, 칠 때가 되면 공격권을 받아 들어온다.

func before_test() -> void:
	AttackTokens.clear()


func after_test() -> void:
	AttackTokens.clear()


func _ai(ring: int = 0) -> EnemyAIData:
	var ai := EnemyAIData.new()
	ai.max_melee_tokens = 2
	ai.hold_radius = 200.0
	ai.token_return_level = 0
	ai.rest_ring_level = ring
	return ai


func _resting(ai: EnemyAIData, id: int = 1, beh: EnemyBehaviourData = null) -> EnemyBrain:
	var b := EnemyBrain.new(ai, beh, id, true)
	b.ready_in = 2.0
	return b


func test_resting_melee_drifts_out_slowly_and_sideways() -> void:
	var ai := _ai()
	var b := _resting(ai)
	b.steer(Vector2.RIGHT, 60.0)
	var d := b.steer(Vector2.RIGHT, 60.0)  # 영웅은 오른쪽 60px
	assert_float(d.x).is_equal_approx(-ai.rest_back_k, 0.001)  # 뒤로, 천천히
	assert_float(absf(d.y)).is_greater(0.1)  # 비스듬히
	assert_bool(AttackTokens.has(1)).is_false()
	assert_bool(b.on_ring).is_true()


func test_just_hit_one_stays_in_the_combo() -> void:
	var ai := _ai()
	var b := _resting(ai)
	b.hit_age = 0.2
	assert_vector(b.steer(Vector2.RIGHT, 80.0)).is_equal(Vector2.RIGHT)
	b.hit_age = ai.rest_hit_stay + 0.1
	assert_float(b.steer(Vector2.RIGHT, 80.0).x).is_less(0.0)


func test_ring_has_two_rows() -> void:
	var ai := _ai()
	var front := _resting(ai, 1).steer(Vector2.RIGHT, 200.0)
	var back := _resting(ai, 2).steer(Vector2.RIGHT, 200.0)
	assert_float(front.x).is_equal_approx(0.0, 0.001)  # 앞줄은 제자리에서 돈다
	assert_float(back.x).is_less(-0.1)  # 뒷줄은 더 바깥
	assert_float(_resting(ai, 2).steer(Vector2.RIGHT, 200.0 + ai.rest_row).x).is_equal_approx(0.0, 0.001)


func test_ready_one_takes_a_token_and_comes_in() -> void:
	var b := _resting(_ai())
	b.steer(Vector2.RIGHT, 200.0)
	b.ready_in = 0.0
	assert_vector(b.steer(Vector2.RIGHT, 200.0)).is_equal(Vector2.RIGHT)
	assert_bool(AttackTokens.has(1)).is_true()
	assert_bool(b.on_ring).is_false()


func test_off_level_keeps_the_old_walk_in() -> void:
	for ring in [-1, 1]:  # 끔 / 어려움부터인데 지금 보통
		assert_vector(_resting(_ai(ring)).steer(Vector2.RIGHT, 60.0)).is_equal(Vector2.RIGHT)


func test_far_resting_melee_still_walks_up() -> void:
	var ai := _ai()
	assert_vector(_resting(ai).steer(Vector2.RIGHT, ai.engage_radius + 1.0)).is_equal(Vector2.RIGHT)


func test_swarmers_hoppers_and_ambushers_keep_their_own_moves() -> void:
	var swarm := EnemyBehaviourData.new()
	swarm.uses_token = false
	var hop := EnemyBehaviourData.new()
	hop.style = EnemyBehaviourData.Style.HOP
	var hide := EnemyBehaviourData.new()
	hide.style = EnemyBehaviourData.Style.AMBUSH
	for beh: EnemyBehaviourData in [swarm, hop, hide]:
		var b := _resting(_ai(), 1, beh)
		assert_vector(b.steer(Vector2.RIGHT, 60.0)).is_equal(Vector2.RIGHT)
		assert_bool(b.on_ring).is_false()


func test_default_data_is_on_from_normal_and_stays_on_the_phone() -> void:
	var ai: EnemyAIData = load("res://data/enemies/enemy_ai.tres")
	assert_bool(EnemyAIData.on(ai.rest_ring_level, 0)).is_true()
	assert_float(ai.hold_radius + ai.rest_row).is_less(300.0)  # 세로 폰 반너비 330 안
	assert_float(ai.hold_radius + ai.rest_row).is_less(ai.engage_radius)  # 뒷줄이 다가오는 문턱 밖이면 들락거린다


## 앞자리(공격권)가 없으면 뛰지 않고 걸어서 고리로 온다. 앞자리를 받은 적만 제 빠르기로.
func test_waiters_walk_while_token_holders_run() -> void:
	var ai := _ai()
	ai.max_melee_tokens = 1
	ai.wait_speed_k = 0.6
	var holder := EnemyBrain.new(ai, null, 1, true)
	var waiter := EnemyBrain.new(ai, null, 2, true)
	assert_vector(holder.steer(Vector2.RIGHT, 270.0)).is_equal(Vector2.RIGHT)
	assert_float(holder.speed_k).is_equal(1.0)
	var d := waiter.steer(Vector2.RIGHT, 350.0)
	assert_float(waiter.speed_k).is_equal_approx(0.6, 0.001)
	assert_float(d.x).is_greater(0.5)  # 다가오되
	assert_float(absf(d.y)).is_greater(0.1)  # 비스듬히
	waiter.steer(Vector2.RIGHT, ai.release_radius + 1.0)
	assert_float(waiter.speed_k).is_equal(1.0)  # 멀면 제 빠르기로 온다


func test_walk_off_keeps_full_speed_outside_engage_radius() -> void:
	var ai := _ai()
	ai.max_melee_tokens = 0
	var b := EnemyBrain.new(ai, null, 1, true)
	assert_vector(b.steer(Vector2.RIGHT, 350.0)).is_equal(Vector2.RIGHT)
	assert_float(b.speed_k).is_equal(1.0)


## 졸병끼리 예고 시작 사이.
func test_grunt_starts_are_spaced() -> void:
	assert_bool(AttackTokens.too_soon(10.0, 0.3)).is_false()  # 아직 아무도
	AttackTokens.note_start(10.0)
	assert_bool(AttackTokens.too_soon(10.2, 0.3)).is_true()
	assert_bool(AttackTokens.too_soon(10.31, 0.3)).is_false()
	assert_bool(AttackTokens.too_soon(10.2, 0.0)).is_false()  # 끔
	assert_bool(AttackTokens.too_soon(3.0, 0.3)).is_false()  # 새 판 (시각이 되돌아감)


func test_overlap_counts_starts_within_a_second() -> void:
	var at: Array[float] = [0.0, 0.1, 0.9, 5.0]
	var o := CrowdTally.overlap(at)
	assert_float(o[0]).is_equal_approx(3.0 / 4.0, 0.001)
	assert_float(o[1]).is_equal_approx(1.0 / 4.0, 0.001)
	assert_float(o[2]).is_equal_approx(1.0 / 4.0, 0.001)
