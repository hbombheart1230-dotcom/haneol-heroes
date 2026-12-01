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
		q.push(func() -> void: ran[0] += 1)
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
	q.push(func() -> void: ran[0] += 1)
	q.tick(5.0)
	q.push(func() -> void: ran[0] += 1)
	q.push(func() -> void: ran[0] += 1)
	assert_int(ran[0]).is_equal(3)
	q.push(func() -> void: ran[0] += 1)
	assert_int(ran[0]).is_equal(3)  # 이 순간 둘을 넘음
	assert_int(q.pending()).is_equal(1)


## 생성기가 줄을 굴린다.
func test_spawner_ticks_its_queue() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.active = true
	var q := CallQueue.of(sp)
	assert_object(CallQueue.of(sp)).is_same(q)
	var ran := [0]
	for i in 3:
		q.push(func() -> void: ran[0] += 1)
	sp.tick(q.data.burst_gap + 0.01)
	assert_int(ran[0]).is_equal(3)
