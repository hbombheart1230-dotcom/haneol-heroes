extends GdUnitTestSuite
## 해룡참 무는 용 (32): 꼬인 용들이 모여 한 마리로 문다 — 어느 쪽 과녁이든 이빨이 몸에 닿고, 머리가 과녁을 보고, 무는 때까지 용이 안 사라진다.

const BODY := 60.0


func _braid(n: int, dir: Vector2) -> YiDragonBraid:
	var fx: YiDragonBraid = auto_free(YiDragonBraid.new())
	fx.data = YiFinisherFrame.get_default().clean_dragon
	fx.braid = YiBraidData.get_default()
	fx.n = n
	fx.dir = dir
	fx.reach = 188.0
	fx.half = deg_to_rad(75.0)
	fx.side = InkDragonFx.sweep_side(dir, fx.half)
	return fx


func test_tooth_lands_on_the_target_from_every_side() -> void:
	for n in [1, 2, 3, 4]:
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]:
			for far in [60.0, 220.0, 330.0]:
				var fx := _braid(n, dir)
				fx._t = fx.last_bite()
				var aim: Vector2 = dir * far
				fx.gather(aim, BODY, HaeryongForms.BITE_AT)
				fx._t = fx.hit_at
				var u := fx.lunge_u(fx.gather_q())
				var head: Vector2 = fx.data.head_size * fx.braid.bite_head
				var tip := fx.line_at(u) + fx.line_way(u) * head.x * (1.0 - fx.data.head_neck)
				assert_float(tip.distance_to(aim)).override_failure_message("%d마리 %s %d" % [n, dir, far]).is_less(BODY)
				assert_float(fx.line_way(u).dot(dir)).is_greater(0.5)


## 함께 문 뒤 모이라는 말이 한두 틀 늦어도 꼬리가 당겨졌다 되돌아오지 않는다.
func test_tail_does_not_jump_before_the_gather() -> void:
	for n in [2, 3, 4]:
		for late in [0, 1, 2]:
			assert_float(_tail_jump(n, late)).override_failure_message("%d마리 %d틀 늦게" % [n, late]).is_less(60.0)


## 마지막 용이 문 뒤부터 모이기 두 틀째까지, 틀 사이 꼬리가 가장 크게 움직인 거리(px).
func _tail_jump(n: int, late: int) -> float:
	var fx := _braid(n, Vector2.UP)
	fx.all_at_once = true
	var most := 0.0
	var was := PackedVector2Array()
	for f in late + 3:
		fx._t = fx.last_bite() + 0.0067 + f / 60.0  # 60틀에서 문 바로 뒤 첫 틀
		if f == late:
			fx.gather(Vector2(40, -190), BODY, HaeryongForms.BITE_AT)
		for i in n:
			var h := fx.strand_p(i, fx._t)
			var way := fx._path(i, fx.tail_p(i, h, fx._t), h, fx.BODY_SEGS, h)
			if not fx.line.is_empty():
				way = fx._gathered(i, way)
			if f > 0:
				most = maxf(most, way[0].distance_to(was[i]))
				was[i] = way[0]
			else:
				was.append(way[0])
	return most


func test_dragon_stays_until_the_bite() -> void:
	for n in [1, 3, 4]:
		var fx := _braid(n, Vector2.UP)
		fx._t = fx.last_bite()
		fx.gather(Vector2(40, -190), BODY, HaeryongForms.BITE_AT)
		assert_float(fx.life()).is_greater(fx.hit_at)
		for k in 20:  # 모이는 동안 몸이 뚝 끊기거나 한 점으로 뭉치지 않는다
			fx._t = lerpf(fx.gather_from, fx.hit_at, k / 19.0)
			var h := fx.strand_p(0, fx._t)
			var way := fx._gathered(0, fx._path(0, fx.tail_p(0, h, minf(fx._t, fx.last_bite())), h, fx.BODY_SEGS, h))
			var long := 0.0
			for i in fx.BODY_SEGS:
				long += way[i].distance_to(way[i + 1])
			assert_float(long).override_failure_message("%d마리 %d째 몸 길이 %d" % [n, k, long]).is_greater(120.0)


## 과녁이 하나뿐이면 (33, 대장전) 이빨이 그 적에게 가서 닿는다: 어느 쪽·거리든, 무는 때까지 움직여도, 끈을 벗어나면 그만 따라간다.
func test_lone_target_is_bitten_where_it_stands() -> void:
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/heavy.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	var body := e.body_radius * e.size_mult
	for n in [1, 2, 3, 4]:
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2(1, -1).normalized()]:
			for far in [70.0, 150.0, 240.0]:
				var fx: InkDragonFx = _braid(n, dir) if n > 1 else auto_free(InkDragonFx.new())
				if n == 1:
					fx.data = YiFinisherFrame.get_default().clean_dragon
					fx.beat = YiFinisherFrame.get_default()
					fx.edge_fit = true
					fx.dir = dir
					fx.reach = 188.0
					fx.half = deg_to_rad(75.0)
				add_child(fx)
				e.global_position = dir * far
				var near := [true]
				fx.hunt(e, func() -> bool: return near[0])
				var tag := "%d마리 %s %d" % [n, dir, far]
				assert_float(fx.tooth(0.0).distance_to(fx.prey_at(e))).override_failure_message(tag).is_less(body)
				assert_float(fx.pull.length()).override_failure_message(tag + " 굽힘").is_less(170.0)
				e.global_position += dir.orthogonal() * 60.0
				fx._t = fx.bite_time() - 0.01
				fx.track()
				assert_float(fx.tooth(0.0).distance_to(fx.prey_at(e))).override_failure_message(tag + " 움직인 뒤").is_less(body)
				var was := fx.pull
				e.global_position += dir * 40.0
				near[0] = false
				fx.track()
				assert_vector(fx.pull).is_equal(was)
				near[0] = true
				fx._t = fx.bite_time() + 0.05
				fx.track()
				assert_vector(fx.pull).is_equal(was)  # 문 뒤에는 그 자리
				remove_child(fx)


## 맞는 때도 하나면 무는 때, 둘이면 예전대로 지나는 때 (몸 앞은 바로).
func test_lone_target_is_hit_at_the_bite() -> void:
	var s := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.tap as HaeryongSkill
	var f := YiFinisherFrame.get_default()
	var es: Array[Enemy] = []
	for x: float in [40.0, 150.0]:
		var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
		e.data = load("res://data/enemies/heavy.tres")
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = Vector2(x, 0.0)
		es.append(e)
	for e in es:
		assert_float(YiFinisherCast.delays_of(s, f, Vector2.ZERO, Vector2.RIGHT, [e] as Array[Enemy])[0]).is_equal_approx(f.hit_window, 0.001)
	assert_float(YiFinisherCast.delays_of(s, f, Vector2.ZERO, Vector2.RIGHT, es)[0]).is_equal(0.0)
	assert_float(YiFinisherCast.delays_of(s, f, Vector2.ZERO, Vector2.RIGHT, es)[1]).is_less(f.hit_window)
