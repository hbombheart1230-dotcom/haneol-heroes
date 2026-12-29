extends GdUnitTestSuite
## 묵포도 넝쿨과 먹비 (33): 넝쿨이 적 떼 쪽으로 뻗고, 닿은 적이 감긴 뒤에 쓰러지고, 영웅 둘레가 비고, 먹 튐이 저마다 다르고, 잎이 떨어져 사라진다.

const EVENT := preload("res://data/stages/setpieces/mukpodo_ripe_grapes.tres")
const SIZE := Vector2(720, 1280)
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const VIEWS: Array[Vector2] = [Vector2(660, 1174), Vector2(720, 1280), Vector2(660, 1467), Vector2(1058, 1174)]  # 실제로 보이는 화면 (16:9, 기준, S20, 폴드 안쪽)
const FAR := Vector2(-9999, -9999)


func after_test() -> void:
	_sweep().live = [] as Array[SetPieceStroke]
	_sweep().drift = Vector2.ZERO
	_sweep().px = Vector2.ZERO
	for n in get_children():
		if n is StageHazards:
			n.free()


func _sweep() -> VineSweepData:
	return EVENT.sweep as VineSweepData


func _plan(foes: PackedVector2Array = PackedVector2Array(), hero: Vector2 = FAR, view: Vector2 = SIZE) -> VinePlan:
	var p := VinePlan.new(EVENT.show.scene as VineSceneData)
	p.size = view
	p.aim(_sweep().strokes, foes, hero, _sweep().grip)
	return p


func _crowd(c: Vector2, far: float = 45.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 8:
		out.append(c + Vector2.from_angle(k * 0.785) * far)
	return out


func _nearest(p: VinePlan, at: Vector2) -> float:
	var best := INF
	for s in p.arms:
		var c := s.curve(p.size)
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
	w.drift = Vector2(-100, 0)  # 영웅이 오른쪽으로 100px 달림: 땅의 같은 자리는 화면에서 100px 왼쪽
	var moved := w.touch_u(foes[0] - Vector2(100, 0), SIZE)
	w.px = SIZE
	assert_float(w.touch_u(foes[0] - Vector2(100, 0), SIZE * 1.2)).override_failure_message("줌이 바뀌어도 땅의 같은 자리").is_equal_approx(moved, 0.0001)
	w.px = Vector2.ZERO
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
	for view in VIEWS:
		for part: Vector2 in [Vector2(0.5, 0.5), Vector2(0.42, 0.35), Vector2(0.83, 0.55), Vector2(0.57, 0.29), Vector2(0.25, 0.44), Vector2(0.63, 0.7), Vector2(0.55, 0.65), Vector2(0.7, 0.73)]:
			for far: float in [45.0, 112.0]:
				var hero := part * view
				var p := _plan(_crowd(hero, far), hero, view)
				var tell := "화면 %s 영웅 %s 떼 %.0f" % [view, part, far]
				for i in range(1, p.arms.size()):  # 비켜 휘어도 갈래는 앞 줄기에 붙어 있다
					var root := p.arms[i].at(0.0, view)
					var gap := INF
					for j in i:
						gap = minf(gap, p.arms[j].curve(view).get_closest_point(root).distance_to(root))
					assert_float(gap).override_failure_message("%s 갈래 %d" % [tell, i]).is_less(30.0)
				assert_float(_nearest(p, hero)).override_failure_message(tell).is_greater_equal(p.d.hero_room)
				assert_bool(p.room_for(p.big, p.d.big_bunch)).override_failure_message("큰 송이: %s" % tell).is_true()
				for n in p.nodes:
					assert_bool(n.bunch == 0.0 or p.room_for(n.at, n.bunch)).is_true()


## 세 사임당 장면의 그림 코드를 예고부터 끝까지 적(졸병·정예)과 함께 실제로 돌린다: 오류 없이 그리고, 졸병은 쓰러지고, 다 끝나면 아무것도 안 그린다.
func test_three_scenes_draw_through_the_timeline() -> void:
	for name: String in ["chochungdo_butterflies", "ojuk_dream_dragon", "mukpodo_ripe_grapes"]:
		var data := load("res://data/stages/setpieces/%s.tres" % name) as BattleEventData
		var hz := StageHazards.new()
		add_child(hz)
		hz.setup([data] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		ev.set_piece = null
		var foes: Array[Enemy] = []
		for k in 3:
			var e: Enemy = ENEMY_SCENE.instantiate()
			var ed := SOLDIER.duplicate() as EnemyData
			ed.is_elite = k == 0
			e.data = ed
			add_child(e)
			e.set_physics_process(false)
			e.global_position = Vector2(-150 + k * 140, -200 + k * 160)
			e.health.max = 5000
			e.health.current = 5000
			foes.append(e)
		ev.begin_warn()
		var show := ev.show_node
		var most := 0
		var before := show.draws
		for k in 15:
			var u := -data.warn_time + 0.1 * k
			ev.clock.warn = -u
			show._physics_process(0.0)
			ev.sweep.tick(u)
			show.queue_redraw()
			await get_tree().process_frame
			most = maxi(most, show.stamps)
		assert_int(most).override_failure_message("%s 그린 묶음 %d" % [name, most]).is_greater(3)  # 그림마다 한 묶음이라 수가 적다
		ev.clock.warn = -1.0
		ev.strike()
		for k in 12:
			show._physics_process(0.1)
			show.queue_redraw()
			await get_tree().process_frame
		assert_int(show.draws - before).override_failure_message("%s: 그림이 끝까지" % name).is_greater_equal(18)
		assert_int(ev.sweep.felled).override_failure_message(name).is_equal(2)
		assert_int(foes[0].health.current).override_failure_message("%s 정예" % name).is_equal(5000 - roundi(data.enemy_damage * data.commander_scale))
		for k in 40:
			show._physics_process(0.1)
		assert_bool(show.active()).is_false()
		for e in foes:
			if is_instance_valid(e):
				e.free()
		hz.free()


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


## 가지가 토막 나지 않는다: 갈래와 잔가지는 붙은 줄기가 거기까지 자란 뒤에만 돋고, 걷힐 때는 갈래가 먼저 다 걷힌 뒤 어미 줄기의 끝이 갈래목을 지난다.
func test_branches_never_float() -> void:
	for view in VIEWS:
		for hero: Vector2 in [FAR, Vector2(0.5, 0.5) * view, Vector2(0.83, 0.55) * view]:
			var p := _plan(_crowd(Vector2(0.55, 0.4) * view), hero, view)
			var tell := "화면 %s 영웅 %s" % [view, hero]
			for a in range(1, p.arms.size()):
				var root := p.arms[a].at(0.0, view)
				var best := INF
				var on := 0
				var t := 0.0
				for j in a:
					var c := p.arms[j].curve(view)
					var off := c.get_closest_offset(root)
					var far := c.sample_baked(off, true).distance_to(root)
					if far < best:
						best = far
						on = j
						t = off / c.get_baked_length()
				for k in 140:
					var u := -1.5 + k * 0.02
					if p.shown(a, u) > 0.001:
						assert_float(p.shown(on, u)).override_failure_message("%s 갈래 %d u %.2f" % [tell, a, u]).is_greater_equal(t - 0.01)
				assert_float(p.shown(a, p.arms[a].to_u)).is_equal(1.0)
				assert_float(p.dry[a].y).is_greater(p.dry[a].x)
			for a in p.arms.size():
				assert_float(p.shown(a, p.d.after_time())).is_equal(0.0)
			for t2: float in [0.2, 0.6, 0.9]:
				var w := p.twig(1, t2, -9.0, 0.05)
				assert_float(p.shown(1, w.x)).is_greater(t2)
				assert_float(w.y).is_greater(w.x)


## 마디(잎·송이)도 줄기가 닿은 뒤에 돋고, 줄기가 걷히기 전에 떨어지기 시작한다.
func test_leaves_hang_on_a_stem_that_is_there() -> void:
	var p := _plan(_crowd(Vector2(400, 480)))
	for n in p.nodes:
		assert_float(p.shown(n.arm, n.tip + 0.001)).is_greater_equal(n.t - 0.01)
		assert_float(p.fallen(n, n.gone + 0.02)).is_greater(0.0)
