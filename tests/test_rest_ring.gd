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
