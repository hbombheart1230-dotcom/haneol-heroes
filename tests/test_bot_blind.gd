extends GdUnitTestSuite
## 봇 관문 (BotBlind): 안 드러난 값만 흔들고, 흔든 것은 모두 되돌린다. 판을 통째로 견주는 것은 tools/sim/ap/blind_gate.gd.


func after_test() -> void:
	BotSwap.back_to(0)


func _attack(level: int, left: float) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.windup = 0.9
	var a := EnemyAttack.new(d)
	a.tell_level = level
	a.state = EnemyAttack.State.WINDUP
	a._timer = left
	return a


func test_only_undisclosed_spots_are_shaken() -> void:
	assert_bool(BotSight.unseen_spot(_attack(0, 0.8))).is_false()  # 보통: 바닥이 처음부터 보인다
	assert_bool(BotSight.unseen_spot(_attack(1, 0.8))).is_true()  # 어려움: 아직 안 떴다
	assert_bool(BotSight.unseen_spot(_attack(1, 0.1))).is_false()  # 떴다
	assert_bool(BotSight.unseen_spot(_attack(2, 0.1))).is_true()  # 지옥
	var leap := _attack(2, 0.5)
	leap.data.leap = true
	assert_bool(BotSight.unseen_spot(leap)).is_false()  # 그림자가 보인다


func test_the_hold_is_hidden_until_the_ring_is_full() -> void:
	var a := _attack(1, 0.5)
	assert_bool(BotBlind.hidden_hold(a)).is_true()
	a._holding = true
	assert_bool(BotBlind.hidden_hold(a)).is_false()


func test_everything_comes_back() -> void:
	var a := _attack(2, 0.5)
	a.target_point = Vector2(5, 6)
	a.late_hold = 0.3
	BotBlind._swap(a, &"target_point", Vector2(70, 0))
	BotBlind._swap(a, &"target_point", Vector2(90, 0))
	BotBlind._swap(a, &"late_hold", 0.9)
	assert_vector(a.target_point).is_equal(Vector2(90, 0))
	BotSwap.back_to(0)
	assert_vector(a.target_point).is_equal(Vector2(5, 6))
	assert_float(a.late_hold).is_equal_approx(0.3, 0.0001)


func test_split_reads_only_the_input_part() -> void:
	var one := PackedStringArray(["1 a | x", "2 b | x"])
	assert_int(BotBlind.first_split(one, PackedStringArray(["1 a | y", "2 b | y"]))).is_equal(-1)
	assert_int(BotBlind.first_split(one, PackedStringArray(["1 a | x", "2 c | x"]))).is_equal(1)
	assert_int(BotBlind.first_split(one, PackedStringArray(["1 a | x"]))).is_equal(1)


func test_outward_stays_away_from_the_hero() -> void:
	assert_vector(BotBlind.outward(Vector2(400, 0), Vector2.ZERO)).is_equal(Vector2(560, 0))


func test_hands_touch_the_real_game() -> void:
	var a := _attack(2, 0.5)
	a.target_point = Vector2(5, 6)
	a._cooldown = 1.0
	BotBlind._swap(a, &"target_point", Vector2(70, 0))
	BotBlind._swap(a, &"_cooldown", 1.7)
	var saw: Variant = BotSwap.real(func() -> Vector2:
		a._cooldown = 3.0  # 게임이 손의 결과로 바꾼 값
		return a.target_point)
	assert_vector(saw).is_equal(Vector2(5, 6))
	assert_vector(a.target_point).is_equal(Vector2(70, 0))
	BotSwap.back_to(0)
	assert_vector(a.target_point).is_equal(Vector2(5, 6))
	assert_float(a._cooldown).is_equal_approx(3.0, 0.0001)


func test_world_split_tells_bot_from_gate() -> void:
	var one := PackedStringArray(["1 a | 77 w1", "2 b | 88 w1"])
	assert_int(BotBlind.first_world(one, PackedStringArray(["1 a | 77 w1", "2 c | 88 w1"]))).is_equal(-1)
	assert_int(BotBlind.first_world(one, PackedStringArray(["1 a | 77 w1", "2 c | 99 w1"]))).is_equal(1)


## 고리는 선이 화면을 지날 때만 드러난 것이다: 다 화면 밖이거나, 화면이 통째로 고리 안이면 아니다.
func test_a_ring_shows_its_middle_only_when_its_line_is_on_screen() -> void:
	var view := Rect2(-100, -200, 200, 400)
	assert_bool(BotBlind.line_in(view, Vector2(300, 0), 250.0)).is_true()
	assert_bool(BotBlind.line_in(view, Vector2(300, 0), 150.0)).is_false()
	assert_bool(BotBlind.line_in(view, Vector2(300, 0), 700.0)).is_false()
