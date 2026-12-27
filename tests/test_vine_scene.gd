extends GdUnitTestSuite
## 묵포도 넝쿨과 먹비 (33): 넝쿨이 적 떼 쪽으로 뻗고, 닿은 적이 감긴 뒤에 쓰러지고, 영웅 둘레가 비고, 먹 튐이 저마다 다르고, 잎이 떨어져 사라진다.

const EVENT := preload("res://data/stages/setpieces/mukpodo_ripe_grapes.tres")
const SIZE := Vector2(720, 1280)
const FAR := Vector2(-9999, -9999)


func after_test() -> void:
	_sweep().live = [] as Array[SetPieceStroke]
	_sweep().drift = Vector2.ZERO


func _sweep() -> VineSweepData:
	return EVENT.sweep as VineSweepData


func _plan(foes: PackedVector2Array = PackedVector2Array(), hero: Vector2 = FAR) -> VinePlan:
	var p := VinePlan.new(EVENT.show.scene as VineSceneData)
	p.size = SIZE
	p.aim(_sweep().strokes, foes, hero, _sweep().grip)
	return p


func _crowd(c: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 8:
		out.append(c + Vector2.from_angle(k * 0.785) * 45.0)
	return out


func _nearest(p: VinePlan, at: Vector2) -> float:
	var best := INF
	for s in p.arms:
		var c := s.curve(SIZE)
		best = minf(best, c.sample_baked(c.get_closest_offset(at), true).distance_to(at))
	return best


func test_vines_reach_for_the_crowd() -> void:
	for c: Vector2 in [Vector2(400, 480), Vector2(520, 820), Vector2(300, 880)]:
		assert_float(_nearest(_plan(_crowd(c)), c)).override_failure_message("떼 %s" % c).is_less(_nearest(_plan(), c) - 20.0)
	assert_vector(EVENT.sweep.strokes[0].points[2]).override_failure_message("자료의 길은 그대로").is_equal_approx(Vector2(0.66, 0.13), Vector2(0.001, 0.001))


func test_wrapped_first_then_felled_when_the_bunch_bursts() -> void:
	var w := _sweep()
	var foes := _crowd(Vector2(400, 480))
	w.live = _plan(foes).arms
	for f in foes:
		var touch := w.touch_u(f, SIZE)
		assert_float(touch).is_less(-0.4)
		assert_float(w.land_u(f, SIZE) - touch).override_failure_message("감긴 채 머무는 시간").is_greater_equal(0.35)
	assert_float(w.land_u(Vector2(360, 1279), SIZE)).is_less_equal(0.0)
	w.drift = Vector2(-100, 0)  # 영웅이 오른쪽으로 100px 달림: 땅의 같은 자리는 화면에서 100px 왼쪽
	var moved := w.touch_u(foes[0] - Vector2(100, 0), SIZE)
	w.drift = Vector2.ZERO
	assert_float(moved).is_equal_approx(w.touch_u(foes[0], SIZE), 0.0001)


func test_bunches_burst_with_the_hit_where_they_hang() -> void:
	var w := _sweep()
	var p := _plan(_crowd(Vector2(400, 480)))
	w.live = p.arms
	var whens := {}
	for n in p.nodes:
		if n.bunch > 0.0:
			assert_float(absf(n.burst - w.land_u(n.at, SIZE))).override_failure_message("송이 %s" % n.at).is_less(0.3)
			assert_float(n.burst).is_less_equal(0.0)
			whens[snappedf(n.burst, 0.02)] = true
	assert_int(whens.size()).override_failure_message("한꺼번에 터지지 않게").is_greater_equal(8)


func test_hero_keeps_his_room() -> void:
	for hero: Vector2 in [Vector2(360, 640), Vector2(300, 440), Vector2(600, 700), Vector2(410, 370), Vector2(180, 560)]:
		var p := _plan(_crowd(hero), hero)
		for i in range(1, p.arms.size()):  # 비켜 휘어도 갈래는 앞 줄기에 붙어 있다
			var root := p.arms[i].at(0.0, SIZE)
			var gap := INF
			for j in i:
				gap = minf(gap, p.arms[j].curve(SIZE).get_closest_point(root).distance_to(root))
			assert_float(gap).override_failure_message("영웅 %s 갈래 %d" % [hero, i]).is_less(30.0)
		assert_float(_nearest(p, hero)).override_failure_message("영웅 %s" % hero).is_greater_equal(p.d.hero_room)
		assert_bool(p.room_for(p.big, p.d.big_bunch)).override_failure_message("큰 송이가 영웅 %s 를 덮지 않게" % hero).is_true()
		for n in p.nodes:
			assert_bool(n.bunch == 0.0 or p.room_for(n.at, n.bunch)).is_true()


func test_splats_differ() -> void:
	var seen := {}
	for k in 20:
		var m := VinePlan.splat_shape(k)
		seen[Vector2i((m.x * 10.0).round())] = true
	assert_int(seen.size()).is_greater_equal(18)


func test_leaves_fall_and_are_gone_at_the_end() -> void:
	var p := _plan()
	for n in p.nodes:
		assert_float(p.fallen(n, 0.1)).is_equal(0.0)
		assert_float(p.fallen(n, p.d.after_time())).is_greater_equal(0.99)


func test_numbers() -> void:
	var d := EVENT.show.scene as VineSceneData
	assert_float(EVENT.enemy_damage * EVENT.commander_scale).is_equal(45.0)
	assert_float(d.big_bunch).is_greater_equal(330.0)
	assert_array(d.warm_textures()).has_size(4)
