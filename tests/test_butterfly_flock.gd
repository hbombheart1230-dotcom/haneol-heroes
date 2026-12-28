extends GdUnitTestSuite
## 초충도 나비 떼 (33): 한 마리씩 다르게 난다 (날갯짓·크기·도는 쪽, 왼날개·오른날개 따로), 앞 나비는 판정 획의 머리, 흩어질 때 고리가 아니다.

const EVENT := preload("res://data/stages/setpieces/chochungdo_butterflies.tres")
const SIZE := Vector2(720, 1280)


func _flock() -> ButterflyFlock:
	return ButterflyFlock.new(EVENT.show.scene as ButterflySceneData)


func test_every_butterfly_flies_its_own_way() -> void:
	var f := _flock()
	var folds := {}
	var sizes := {}
	var rates := {}
	var turns := {}
	var uneven := 0
	for i in f.width.size():
		var w := f.wings(i, -0.5)
		folds[snappedf(w.x, 0.02)] = true
		sizes[snappedf(f.width[i], 1.0)] = true
		rates[snappedf(f.hz[i], 0.1)] = true
		turns[f.turn[i]] = true
		uneven += 1 if absf(w.x - w.y) > 0.01 else 0
	assert_int(folds.size()).is_greater(20)
	assert_int(sizes.size()).is_greater(30)
	assert_int(rates.size()).is_greater(12)
	assert_int(turns.size()).is_equal(2)
	assert_int(uneven).override_failure_message("왼날개와 오른날개가 따로 접혀야").is_greater(f.width.size() / 2)


func test_colours_are_mixed_and_only_the_front_is_big() -> void:
	var f := _flock()
	var seen := {}
	var big := 0
	for i in f.width.size():
		seen[f.kind[i]] = int(seen.get(f.kind[i], 0)) + 1
		if f.width[i] > f.d.small.y:
			big += 1
			assert_float(f.lag[i]).override_failure_message("큰 나비는 앞쪽만").is_less_equal(0.31)
	assert_int(seen.size()).is_equal(3)
	assert_bool(seen[0] < seen[1] and seen[0] < seen[2]).override_failure_message("흰 나비·호랑나비가 옥빛보다 많게 (잎으로 보이지 않게)").is_true()
	assert_int(big).is_between(3, 10)
	assert_int(f.d.crowd.cells.x).is_equal(f.d.kinds.size())
	assert_int(f.d.tones.size()).is_equal(f.d.kinds.size())


func test_big_ones_keep_a_body_apart_and_flap_in_turn() -> void:
	var f := _flock()
	var s := EVENT.sweep.strokes[0]
	var bigs: Array[int] = []
	for i in f.width.size():
		if f.width[i] > f.d.small.y:
			bigs.append(i)
	var folds := {}
	for i in bigs:
		folds[snappedf(f.wings(i, -0.5).x, 0.05)] = true
	assert_int(folds.size()).override_failure_message("날갯짓 때가 어긋나야").is_greater_equal(bigs.size() - 2)
	for k in 42:
		var u := -0.98 + k * 0.02
		for a in bigs.size():
			for b in a:
				var far := f.pose(bigs[a], u, s, SIZE).origin.distance_to(f.pose(bigs[b], u, s, SIZE).origin)
				assert_float(far).override_failure_message("u %.2f: %d와 %d" % [u, a, b]).is_greater(95.0)


func test_room_around_the_hero_stays_empty() -> void:
	var c := Vector2(300, 700)
	for k in 60:
		var p := c + Vector2.from_angle(k * 0.7) * k * 4.0
		assert_float(ButterflyFlock.around(p, c, 100.0).distance_to(c)).is_greater_equal(99.9)
	var far := c + Vector2(181, 0)
	assert_vector(ButterflyFlock.around(far, c, 100.0)).is_equal(far)


func test_leader_is_the_head_of_the_hit_stroke() -> void:
	var f := _flock()
	var s := EVENT.sweep.strokes[0]
	var d := f.d
	assert_float(f.lag[0]).is_equal(0.0)
	for u: float in [-1.0, -0.7, -0.4, -0.15]:
		var far := f.pose(0, u, s, SIZE).origin.distance_to(s.head(u, SIZE))
		assert_float(far).override_failure_message("u %.2f" % u).is_less(d.lane * 1.35 + d.sway.length() + 1.0)


func test_flight_covers_the_screen_both_ways() -> void:
	var f := _flock()
	var s := EVENT.sweep.strokes[0]
	var seen := {}
	for k in 24:
		for i in f.width.size():
			var p := f.pose(i, -1.15 + k * 0.05, s, SIZE).origin / SIZE
			if p.x >= 0.0 and p.x < 1.0 and p.y >= 0.0 and p.y < 1.0:
				seen[Vector2i(int(p.x * 3.0), int(p.y * 4.0))] = true
	assert_int(seen.size()).override_failure_message("화면 3 × 4칸 가운데 지나간 칸").is_greater_equal(11)


func test_parting_is_not_a_ring() -> void:
	var f := _flock()
	var s := EVENT.sweep.strokes[0]
	var c := Vector2.ZERO
	var at := PackedVector2Array()
	for i in f.width.size():
		at.append(f.pose(i, 0.4, s, SIZE).origin)
		c += at[i] / f.width.size()
	var mean := 0.0
	for p in at:
		mean += p.distance_to(c) / at.size()
	var dev := 0.0
	for p in at:
		dev += absf(p.distance_to(c) - mean) / at.size()
	assert_float(dev / mean).override_failure_message("가운데에서 떨어진 거리가 고르면 고리").is_greater(0.25)


func test_grunts_on_the_path_fall_in_order_and_commander_takes_45() -> void:
	var w := EVENT.sweep
	var low := w.land_u(Vector2(0.3, 0.9) * SIZE, SIZE)
	var mid := w.land_u(Vector2(0.55, 0.54) * SIZE, SIZE)
	var high := w.land_u(Vector2(0.4, 0.17) * SIZE, SIZE)
	assert_bool(low < mid and mid < high and high <= 0.0).is_true()
	assert_float(EVENT.enemy_damage * EVENT.commander_scale).is_equal(45.0)
	assert_float(EVENT.show.scene.after_time()).is_less_equal(1.0)


## 산 적 위에서는 성기다: 비키는 나비는 몸 하나 위에 머물지 않고, 몇은 그대로 지나간다. 밀린 거리는 끝이 있고 멀면 그대로.
func test_thin_over_living_foes() -> void:
	var f := _flock()
	var over := 0
	for i in f.width.size():
		over += 0 if f.dodges(i) else 1
	assert_float(over / float(f.width.size())).is_between(0.1, 0.4)
	var foe := PackedVector2Array([Vector2(300, 700)])
	for k in 40:
		var p := foe[0] + Vector2.from_angle(k * 0.7) * (4.0 + k * 1.4)
		var q := p + ButterflyFlock.aside(p, foe, f.d.foe_room, f.d.foe_push)
		assert_float(q.distance_to(foe[0])).is_greater_equal(f.d.foe_room - 0.1)
	var packed := PackedVector2Array()
	for k in 12:
		packed.append(Vector2(300 + k * 6, 700))
	assert_float(ButterflyFlock.aside(Vector2(290, 700), packed, f.d.foe_room, f.d.foe_push).length()).is_less_equal(f.d.foe_push + 0.01)
	assert_vector(ButterflyFlock.aside(Vector2(600, 700), foe, f.d.foe_room, f.d.foe_push)).is_equal(Vector2.ZERO)


## 날개는 거의 다 접혔다가 활짝 펴진다.
func test_wings_close_and_open() -> void:
	var f := _flock()
	for i in f.width.size():
		var lo := 1.0
		var hi := 0.0
		for k in 60:
			var w := f.wings(i, -1.0 + k * 0.016)
			lo = minf(lo, minf(w.x, w.y))
			hi = maxf(hi, maxf(w.x, w.y))
		assert_float(lo).is_less(0.35)
		assert_float(hi).is_greater(0.9)
