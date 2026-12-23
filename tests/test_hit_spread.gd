extends GdUnitTestSuite
## 여럿을 한꺼번에 때린 틀 (HitSpread, 메인 12-23): 겨눈 적과 가까운 셋의 먹 방울·입자는 그 틀, 나머지는 다음 두 틀. 하나도 잃지 않는다.

var _done: Array = []


func before_test() -> void:
	_done = []
	HitSpread.clear()
	HitSpread.on = true


func after_test() -> void:
	HitSpread.clear()
	HitSpread.on = true


func _mark(i: int) -> void:
	_done.append(i)


func _feedback() -> Feedback:
	var fb: Feedback = auto_free(Feedback.new())
	add_child(fb)
	fb.set_process(false)  # 틀은 시험이 넘긴다
	return fb


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	p.facing = Vector2.LEFT
	return p


func _foes(at: Array) -> Array:
	return at.map(func(v: Vector2) -> Node2D:
		var n: Node2D = auto_free(Node2D.new())
		add_child(n)
		n.global_position = v
		return n)


func test_aimed_first_then_nearest() -> void:
	var at := [Vector2(50, 0), Vector2(-90, 0), Vector2(80, 0), Vector2(60, 60), Vector2(400, 0)]
	assert_array(HitSpread.order_of(at, Vector2.ZERO, Vector2.LEFT)).is_equal([1, 0, 2, 3, 4])  # 보는 쪽(왼쪽)의 적이 첫째
	assert_int(HitSpread.order_of(at, Vector2.ZERO, Vector2.ZERO)[0]).is_equal(0)  # 보는 쪽이 없으면 가장 가까운 적


func test_twelve_hits_spread_over_three_frames_and_none_lost() -> void:
	_feedback()
	var p := _player()
	var foes := _foes(range(12).map(func(i: int) -> Vector2: return Vector2(40.0 + 20.0 * i, 0)))
	for i in 12:
		for twice in 2:  # 적마다 할 일 둘 (먹 방울 + 입자)
			HitSpread.put(foes[i], _mark.bind(i))
	assert_array(_done).is_empty()  # 때린 물리 틀에는 만들지 않는다
	HitSpread.flush(p)
	assert_int(_done.size()).is_equal(8)
	for i in 4:
		assert_int(_done.count(i)).is_equal(2)
	HitSpread.flush(p)
	assert_int(_done.size()).is_equal(16)
	HitSpread.flush(p)
	for i in 12:
		assert_int(_done.count(i)).is_equal(2)
	HitSpread.flush(p)
	assert_int(_done.size()).is_equal(24)


func test_four_or_fewer_all_in_the_same_frame() -> void:
	_feedback()
	var foes := _foes([Vector2(10, 0), Vector2(500, 0), Vector2(900, 0), Vector2(0, 700)])
	for i in 4:
		HitSpread.put(foes[i], _mark.bind(i))
	HitSpread.flush(_player())
	assert_int(_done.size()).is_equal(4)


func test_runs_at_once_without_feedback_or_when_off() -> void:
	var foe: Node2D = _foes([Vector2.ZERO])[0]
	HitSpread.put(foe, _mark.bind(1))
	assert_array(_done).is_equal([1])  # 화면 층이 없으면 부른 자리에서
	_feedback()
	HitSpread.put(null, _mark.bind(2))
	HitSpread.on = false
	HitSpread.put(foe, _mark.bind(3))
	assert_array(_done).is_equal([1, 2, 3])


## 낼 곳이 사라진 뒤에는 조용히 버린다 (판이 바뀜).
func test_freed_target_is_skipped() -> void:
	_feedback()
	var gone := Node2D.new()
	HitSpread.put(_foes([Vector2.ZERO])[0], gone.set_rotation.bind(1.0))
	gone.free()
	HitSpread.flush(_player())
	assert_array(_done).is_empty()
