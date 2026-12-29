extends GdUnitTestSuite
## 4군 숲 매복 (33, 메인 12-28): 양옆 풀숲이 먼저 흔들리고 숨을 멈춘 뒤, 양쪽에서 튀어나온 군사가 저마다 한 적을 획이 닿는 때에 베고, 겨눈 채 섰다가 나온 쪽으로 물러난다 (36).

const EVENT := preload("res://data/stages/setpieces/four_garrisons_pajeo.tres")
const SIZE := Vector2(660, 1174)


func _d() -> AmbushSceneData:
	return EVENT.show.scene as AmbushSceneData


func _foes() -> Array[Vector2]:
	return [Vector2(90, 300), Vector2(250, 420), Vector2(300, 800), Vector2(410, 350), Vector2(600, 640)]


func test_damage_and_call_values_stay() -> void:
	assert_int(EVENT.enemy_damage).is_equal(60)
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_int(EVENT.hero_damage).is_equal(0)
	assert_float(EVENT.warn_time).is_equal(2.6)
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)


func test_covers_come_first_then_hold_breath_then_burst() -> void:
	var d := _d()
	var burst := EVENT.sweep.strokes[0].from_u
	assert_float(d.cover_lead - AmbushCovers.RISE).override_failure_message("다 들어온 뒤 숨 멈춤").is_between(0.2, 0.6)
	assert_float(EVENT.warn_time + burst - d.cover_lead).override_failure_message("숨는 곳도 예고 안에서").is_greater(0.0)
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		assert_float(m.go_u).is_greater(burst - 0.35)


## 화면 어디나 큰 타 전에 획이 닿고 (맞는 범위 그대로), 양옆이 먼저 · 가운데가 나중.
func test_whole_screen_is_swept_from_both_sides() -> void:
	for y in [0.0, 0.5, 1.0]:
		var edge := EVENT.sweep.land_u(Vector2(5, SIZE.y * y), SIZE)
		var mid := EVENT.sweep.land_u(Vector2(SIZE.x * 0.5, SIZE.y * y), SIZE)
		assert_float(edge).is_less(mid)
		assert_float(mid).is_less(0.0)
		assert_float(EVENT.sweep.land_u(Vector2(SIZE.x - 5, SIZE.y * y), SIZE)).is_equal_approx(edge, 0.01)
	assert_float(EVENT.sweep.blow(Vector2(100, 500), SIZE).x).is_greater(0.9)  # 군사가 달려온 쪽에서 밀려
	assert_float(EVENT.sweep.blow(Vector2(560, 500), SIZE).x).is_less(-0.9)


func test_each_foe_gets_a_man_whose_blade_lands_when_it_falls() -> void:
	var d := _d()
	var men := AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE)
	for side in [1.0, -1.0]:
		assert_int(men.filter(func(m: AmbushPlan.Man) -> bool: return m.side == side).size()).is_between(d.least, d.crowd.count / 2)
	for p in _foes():
		var near := men.filter(func(m: AmbushPlan.Man) -> bool: return m.target and m.hit.distance_to(p) < d.stand_off + 10.0)
		assert_int(near.size()).is_equal(1)
		var man: AmbushPlan.Man = near[0]
		assert_float((p.x - AmbushPlan.foot(d, man, man.hit_u, 1.0).x) * man.side).override_failure_message("적은 늘 칼 앞에").is_greater(40.0)
		assert_float(near[0].hit_u).is_equal_approx(EVENT.sweep.land_u(p, SIZE), 0.001)
		assert_int(AmbushPlan.cut_cell(d, near[0], near[0].hit_u + 0.001)).is_equal(d.cut_strike)


func test_men_start_and_end_off_screen() -> void:
	var d := _d()
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		assert_bool(Rect2(Vector2.ZERO, SIZE).has_point(AmbushPlan.foot(d, m, m.go_u, 1.0))).is_false()
		var end := AmbushPlan.foot(d, m, d.after, 1.0 - d.crowd.uneven_speed).x
		assert_bool(end < 0.0 or end > SIZE.x).override_failure_message("끝나기 전에 다 빠져나간다").is_true()


## 정예·중장은 큰 타에 피해가 들어가므로 그때 양쪽에서 칼이 떨어진다.
func test_strong_foe_is_cut_from_both_sides_at_the_big_blow() -> void:
	var men := AmbushPlan.make(_d(), EVENT.sweep, _foes(), SIZE, [Vector2(330, 500)] as Array[Vector2])
	var on := men.filter(func(m: AmbushPlan.Man) -> bool: return m.target and m.hit_u == 0.0)
	assert_int(on.size()).is_equal(2)
	assert_float(on[0].side * on[1].side).is_equal(-1.0)


## 큰 타를 맡은 군사도, 넓은 화면에서도 끝나기 전에 다 나간다.
func test_men_on_strong_foes_leave_in_time_on_wide_screens() -> void:
	var d := _d()
	for w in [660.0, 1100.0]:
		var at: Array[Vector2] = [Vector2(w * 0.1, 400), Vector2(w * 0.5, 600), Vector2(w * 0.9, 800)]
		for m in AmbushPlan.make(d, EVENT.sweep, _foes(), Vector2(w, 1174), at):
			var x := AmbushPlan.foot(d, m, d.after - 0.15, 1.0 - d.crowd.uneven_speed).x
			assert_bool(x < 0.0 or x > w).override_failure_message("폭 %d: x %d" % [w, x]).is_true()


## 영웅이 달려 화면이 움직이면 숨은 자리는 화면 끝을 따라가고, 적 앞자리는 땅에 남는다.
func test_hiding_place_follows_the_screen() -> void:
	var d := _d()
	var m := AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE)[0]
	var lag := Vector2(200, 0)
	assert_vector(AmbushPlan.foot(d, m, m.go_u, 1.0, lag)).is_equal_approx(m.from + lag, Vector2.ONE)
	assert_vector(AmbushPlan.foot(d, m, m.hit_u - 0.001, 1.0, lag)).is_equal_approx(m.hit, Vector2.ONE)


## 적이 한곳에 몰려도 몸이 위아래로 포개지지 않는다 (35 메인: "탑처럼 쌓이는 것이 제일 나쁩니다"): 같은 세로줄이면 높이가 한 몸 가까이 떨어진다.
func test_men_keep_apart_even_on_a_tight_crowd() -> void:
	var d := _d()
	var foes: Array[Vector2] = [Vector2(170, 180), Vector2(230, 240), Vector2(120, 260), Vector2(480, 200), Vector2(520, 250), Vector2(560, 300)]
	var men := AmbushPlan.make(d, EVENT.sweep, foes, SIZE)
	for u in [-1.1, -0.9, -0.75, -0.6, -0.45, -0.3]:
		var at := PackedVector2Array()
		for m in men:
			at.append(AmbushPlan.foot(d, m, u, 1.0))
		var push := AmbushPlan.apart(at, d.gap)
		for i in at.size():
			for k in range(i + 1, at.size()):
				var dx := absf(at[i].x - at[k].x)
				if dx > d.gap.x * 0.4:
					continue
				var far := absf(at[i].y + push[i] - at[k].y - push[k])
				assert_float(far).override_failure_message("u %.2f: %d·%d 높이 사이 %.0f" % [u, i, k, far]).is_greater(70.0)


## 벤 군사는 겨눈 채 0.3초쯤 섰다가 나온 쪽으로 물러난다: 화면 가운데로 몰려 탑이 되지 않게.
func test_men_stand_then_fall_back_to_their_own_side() -> void:
	var d := _d()
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		var a := AmbushPlan.foot(d, m, m.hit_u + 0.01, 1.0).x
		assert_float(AmbushPlan.foot(d, m, m.hit_u + d.rest - 0.01, 1.0).x).is_equal_approx(a, 0.5)
		assert_float((AmbushPlan.foot(d, m, m.hit_u + d.rest + 0.15, 1.0).x - a) * m.side).is_less(-90.0)
	assert_float(d.rest - d.cut_hold).is_greater(0.29)


## 가운데 적 앞에서는 칼을 들고 기다렸다 벤다: 달려오다 바로 베면 멈춘 것이 안 읽힌다. 기다림은 저마다 다르다.
func test_men_wait_with_the_blade_up() -> void:
	var d := _d()
	var waits: Array[float] = []
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		if m.target and absf(m.foe.x - SIZE.x * 0.5) < 100.0:
			waits.append(m.wait)
			assert_int(AmbushPlan.cut_cell(d, m, AmbushPlan.stop_u(d, m) + 0.01)).is_equal(0)
			assert_int(AmbushPlan.cut_cell(d, m, m.hit_u + d.cut_hold + 0.1)).is_equal(d.cut_frames - 1)
	assert_float(waits.min()).is_greater(0.04)
	assert_float(waits.max() - waits.min()).is_greater(0.05)


## 쓰러지는 때가 바뀌어도 멈추는 때와 발 자리는 그대로, 칼 닿는 때만 맞춘다.
func test_retime_moves_only_the_blow() -> void:
	var d := _d()
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		if not m.target:
			continue
		var stop := AmbushPlan.stop_u(d, m)
		var at := AmbushPlan.foot(d, m, stop - 0.05, 1.0)
		for by: float in [0.3, -0.9]:
			AmbushPlan.retime(d, m, m.hit_u + by, SIZE.x)
			assert_float(AmbushPlan.stop_u(d, m)).is_equal_approx(stop, 0.0001)
			assert_vector(AmbushPlan.foot(d, m, stop - 0.05, 1.0)).is_equal_approx(at, Vector2.ONE * 0.01)
			assert_float(m.wait).is_greater_equal(-0.0001)


## 멈춰 선 군사는 안 밀리고 달리는 군사가 다 비킨다.
func test_runner_gives_way_to_a_standing_man() -> void:
	var push := AmbushPlan.apart(PackedVector2Array([Vector2(100, 300), Vector2(110, 310)]), Vector2(135, 100), [true, false] as Array[bool])
	assert_float(push[0]).is_equal(0.0)
	assert_float(push[1]).is_greater(80.0)


## 떼가 와도 졸병 대부분이 제 군사 앞에서 쓰러진다.
func test_most_of_a_crowd_falls_in_front_of_a_man() -> void:
	var foes: Array[Vector2] = []
	for k in 14:
		foes.append(SIZE * (Vector2(0.5, 0.5) + 0.4 * Vector2(sin(k * 2.4), cos(k * 1.7 + 0.6))))
	var men := AmbushPlan.make(_d(), EVENT.sweep, foes, SIZE).filter(func(m: AmbushPlan.Man) -> bool: return m.target)
	assert_int(men.size()).is_greater_equal(10)


## 무리를 복사해 붙인 듯 보이지 않게: 치는 때·나오는 때·크기가 저마다 다르다.
func test_men_differ() -> void:
	var d := _d()
	assert_float(d.crowd.uneven_size).is_equal_approx(0.06, 0.001)
	assert_float(d.hero_clear).is_greater_equal(100.0)
	var hits := {}
	var goes := {}
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		hits[snappedf(m.hit_u, 0.01)] = true
		goes[snappedf(m.go_u, 0.005)] = true
	assert_int(hits.size()).is_greater(5)
	assert_int(goes.size()).is_greater(5)


## 위아래로 이웃한 군사는 늘 다른 사람이다 (칼·창·큰 칼).
func test_neighbours_are_different_men() -> void:
	var men := AmbushPlan.make(_d(), EVENT.sweep, _foes(), SIZE)
	men.sort_custom(func(a: AmbushPlan.Man, b: AmbushPlan.Man) -> bool: return a.hit.y < b.hit.y)
	for i in range(1, men.size()):
		assert_int(men[i].body).is_not_equal(men[i - 1].body)


## 숨는 곳은 구역 바닥에 맞게 (숲 = 자라는 풀, 공사장·마을 = 밀고 들어오는 것), 적이 선 높이는 비킨다.
func test_covers_fit_the_zone_and_leave_foes_open() -> void:
	var d := _d()
	assert_bool(AmbushCovers.pick(d, 0).grows).is_true()
	for z in [1, 2]:
		assert_bool(AmbushCovers.pick(d, z).grows).is_false()
	assert_object(AmbushCovers.pick(d, 1)).is_not_same(AmbushCovers.pick(d, 2))
	assert_object(AmbushCovers.pick(d, 9)).is_same(AmbushCovers.pick(d, 2))
	for c in d.covers:
		assert_int(c.tall.size()).is_equal(c.pics.size())
		assert_int(c.sink.size()).is_equal(c.pics.size())
	var foes := _foes()
	var at := AmbushCovers.place(d, SIZE, foes)
	assert_int(at.size()).is_greater_equal(4)
	for s in at:
		for p in foes:
			if (p.x if s.x > 0.0 else SIZE.x - p.x) < 170.0:
				assert_float(absf(p.y - s.y)).is_greater_equal(d.cover_clear)


## 바닥 소품(목책 따위) 위에는 놓지 않고 비켜 놓는다.
func test_covers_do_not_stand_on_floor_props() -> void:
	var d := _d()
	var none: Array[Vector2] = []
	var open := AmbushCovers.place(d, SIZE, none)
	var first := open[0]
	var box := Rect2(0, first.y - 60, 120, 60)
	var props: Array[Rect2] = [box]
	var left := AmbushCovers.place(d, SIZE, none, props).filter(func(s: Vector3) -> bool: return s.x > 0.0)
	assert_int(left.size()).is_greater_equal(2)
	for s: Vector3 in left:
		assert_bool(s.y <= box.position.y or s.y - AmbushCovers.ROOM.y >= box.end.y).is_true()


## 엇갈려 지나갈 때도 셋이 한 덩어리로 겹치지 않는다 (겹쳐도 둘까지).
func test_never_three_bodies_in_one_heap() -> void:
	var d := _d()
	var men := AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE)
	for f in 80:
		var u := -1.6 + f * 0.03
		var at := PackedVector2Array()
		for m in men:
			at.append(AmbushPlan.foot(d, m, u, 1.0))
		var push := AmbushPlan.apart(at, d.gap)
		for i in at.size():
			if at[i].x < 0.0 or at[i].x > SIZE.x or u < men[i].go_u:
				continue
			var near := 0
			for k in at.size():
				if k != i and u >= men[k].go_u and absf(at[k].x - at[i].x) < 62.0 and absf(at[k].y + push[k] - at[i].y - push[i]) < 96.0:
					near += 1
			assert_int(near).override_failure_message("u %.2f 군사 %d에 %d명 겹침" % [u, i, near]).is_less_equal(1)


## 화면이 움직여 안쪽으로 들어온 숨는 곳은 옅어져 사라지고, 제자리(가장자리)에서는 온전히 보인다.
func test_covers_fade_when_the_screen_moves_over_them() -> void:
	for c in _d().covers:
		var rim := c.inset + 26.0
		assert_float(AmbushCovers.edge_fade(rim, 1.0, SIZE.x)).is_equal(1.0)
		assert_float(AmbushCovers.edge_fade(SIZE.x - rim, -1.0, SIZE.x)).is_equal(1.0)
	assert_float(AmbushCovers.edge_fade(SIZE.x * 0.5, 1.0, SIZE.x)).is_equal(0.0)
	assert_float(AmbushCovers.edge_fade(SIZE.x * 0.5, -1.0, SIZE.x)).is_equal(0.0)


## 비켜 갈 네모: 보이는 소품·구역 표지는 세고, 숨긴 소품은 안 센다. 무대가 없으면 비어 있다.
func test_floor_boxes_follow_what_is_really_on_the_floor() -> void:
	assert_array(AmbushCovers.floor_boxes(null, Vector2.ZERO)).is_empty()
	var arena := auto_free(Arena.new()) as Arena
	add_child(arena)
	arena.apply_theme(load("res://data/stages/four_garrisons_1443.tres"))
	var shown := AmbushCovers.floor_boxes(arena.hazards, Vector2.ZERO).size()
	var pics := arena.props.items.filter(func(it: Array) -> bool: return it[1] == 2).size()
	assert_int(pics).is_greater(0)
	assert_int(shown).is_greater_equal(pics + arena.landmarks.items.size())
	arena.props.visible = false
	assert_int(AmbushCovers.floor_boxes(arena.hazards, Vector2.ZERO).size()).is_equal(shown - pics)


## 큰 소품 꼭대기에는 아무도 서지 않는다: 옆으로 비켜 서고, 칼이 안 닿게 되면 치지 않고 받친다.
func test_nobody_stands_on_top_of_a_prop() -> void:
	var a := Rect2(100, 400, 200, 300)
	var b := Rect2(280, 380, 200, 300)
	assert_float(PropOccluders.side_step(Vector2(200, 650), [a] as Array[Rect2])).is_equal(0.0)  # 소품 앞
	assert_float(PropOccluders.side_step(Vector2(200, 350), [a] as Array[Rect2])).is_equal(0.0)  # 한참 뒤
	for at: Vector2 in [Vector2(200, 370), Vector2(150, 420), Vector2(270, 450)]:
		var dx := PropOccluders.side_step(at, [a, b] as Array[Rect2])
		assert_float(absf(dx)).is_between(1.0, 400.0)
		for r: Rect2 in [a, b]:
			assert_bool(PropOccluders.on_top(at + Vector2(dx, 0), r)).is_false()
	assert_float(PropOccluders.side_step(Vector2(200, 420), [a] as Array[Rect2], 150.0, 250.0)).is_equal(INF)
	var d := _d()
	var moved := 0
	for one in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		var props: Array[Rect2] = [Rect2(one.hit.x - 14 if one.side > 0.0 else one.hit.x - 126, one.hit.y - 20, 140, 260)]
		for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE, [], props):
			assert_bool(PropOccluders.on_top(m.hit, props[0])).override_failure_message("소품 위에 섬 %s" % m.hit).is_false()
			if m.target:
				moved += int(absf((m.foe.x - m.hit.x) * m.side - d.stand_off) > 1.0)
				assert_float((m.foe.x - m.hit.x) * m.side).is_between(84.0, 151.0)
	assert_int(moved).is_greater(0)
