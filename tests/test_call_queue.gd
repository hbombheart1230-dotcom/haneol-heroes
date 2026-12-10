extends GdUnitTestSuite
## 부르기 공용 줄 (CallQueue, 사용자 2026-12-01): 한 순간 burst_max 묶음까지 바로, 나머지는 burst_gap마다 burst_max씩, 버리지 않는다.


func _q(burst: int, gap: float) -> CallQueue:
	var d := CallQueueData.new()
	d.burst_max = burst
	d.burst_gap = gap
	return CallQueue.new(d)


func test_data_values() -> void:
	var d := CallQueueData.get_default()
	assert_int(d.burst_max).is_equal(2)
	assert_float(d.burst_gap).is_equal(1.5)


func test_two_now_rest_spaced_none_dropped() -> void:
	var q := _q(2, 1.5)
	var ran := [0]
	for i in 5:
		q.push(func() -> bool:
			ran[0] += 1
			return true)
	assert_int(ran[0]).is_equal(2)
	assert_int(q.pending()).is_equal(3)
	q.tick(1.0)
	assert_int(ran[0]).is_equal(2)  # 간격 전
	q.tick(0.6)
	assert_int(ran[0]).is_equal(4)
	q.tick(1.6)
	assert_int(ran[0]).is_equal(5)
	assert_int(q.pending()).is_equal(0)


## 한참 뒤의 부르기는 새 순간: 바로 선다.
func test_later_call_runs_at_once() -> void:
	var q := _q(2, 1.5)
	var ran := [0]
	q.push(func() -> bool:
			ran[0] += 1
			return true)
	q.tick(5.0)
	q.push(func() -> bool:
			ran[0] += 1
			return true)
	q.push(func() -> bool:
			ran[0] += 1
			return true)
	assert_int(ran[0]).is_equal(3)
	q.push(func() -> bool:
			ran[0] += 1
			return true)
	assert_int(ran[0]).is_equal(3)  # 이 순간 둘을 넘음
	assert_int(q.pending()).is_equal(1)


## 앞의 일이 '지금은 안 됨'(false)이면 차례를 미룬다: 뒤 일도 기다리고, 몫을 쓰지 않는다, 버리지 않는다.
func test_blocked_front_waits_in_order() -> void:
	var q := _q(2, 1.5)
	var open := [false]
	var order: Array = []
	q.push(func() -> bool:
		if not open[0]:
			return false
		order.append("a")
		return true)
	q.push(func() -> bool:
		order.append("b")
		return true)
	assert_array(order).is_empty()
	assert_int(q.pending()).is_equal(2)
	q.tick(5.0)
	assert_array(order).is_empty()
	open[0] = true
	q.tick(0.1)
	assert_array(order).is_equal(["a", "b"])  # 둘 다 이 순간 몫 안 (막혀 있던 동안 몫을 안 썼다)


## 생성기가 줄을 굴린다.
func test_spawner_ticks_its_queue() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.active = true
	var q := CallQueue.of(sp)
	assert_object(CallQueue.of(sp)).is_same(q)
	var ran := [0]
	for i in 3:
		q.push(func() -> bool:
			ran[0] += 1
			return true)
	sp.tick(q.data.burst_gap + 0.01)
	assert_int(ran[0]).is_equal(3)


## 대형을 세운 일 뒤에는 한 박자 쉰다 (두 대형이 한 순간에 서지 않게); 무리끼리는 그대로 둘까지. 끄면 예전대로.
func test_formation_closes_the_moment() -> void:
	for alone in [true, false]:
		var q := _q(2, 1.5)
		q.data.formation_alone = alone
		var ran := [0]
		var form := func() -> bool:
			ran[0] += 1
			q.formation_stood()
			return true
		q.push(form)
		q.push(form)
		assert_int(ran[0]).is_equal(1 if alone else 2)
		assert_bool(q.resting_for_formation()).is_equal(alone)
		q.tick(1.0)
		assert_int(ran[0]).is_equal(1 if alone else 2)
		q.tick(0.6)
		assert_int(ran[0]).is_equal(2)
	var q2 := _q(2, 1.5)
	q2.formation_stood()  # 줄 밖에서 알린 것은 다음 일에 남지 않는다
	var n := [0]
	for i in 2:
		q2.push(func() -> bool:
			n[0] += 1
			return true)
	assert_int(n[0]).is_equal(2)
