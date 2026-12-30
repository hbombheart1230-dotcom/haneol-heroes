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


## 함께 문 뒤 모이라는 말이 한두 틀 늦어도 꼬리가 당겨졌다 되돌아오지 않는다 (기다림이 없으면 뛴다).
func test_tail_does_not_jump_before_the_gather() -> void:
	for n in [2, 3, 4]:
		for late in [0, 1, 2]:
			assert_float(_tail_jump(n, late, YiBraidData.get_default().bite_wait)).override_failure_message("%d마리 %d틀 늦게" % [n, late]).is_less(60.0)
	assert_float(_tail_jump(4, 2, 0.0)).override_failure_message("기다림 없이도 안 뛰면 이 시험은 헛것").is_greater(60.0)


## 마지막 용이 문 뒤부터 모이기 두 틀째까지, 틀 사이 꼬리가 가장 크게 움직인 거리(px).
func _tail_jump(n: int, late: int, wait: float) -> float:
	var fx := _braid(n, Vector2.UP)
	fx.all_at_once = true
	fx.tail_wait = wait
	var most := 0.0
	var was := PackedVector2Array()
	for f in late + 3:
		fx._t = fx.last_bite() + 0.0067 + f / 60.0  # 60틀에서 문 바로 뒤 첫 틀
		if f == late:
			fx.gather(Vector2(40, -190), BODY, HaeryongForms.BITE_AT)
		for i in n:
			var h := fx.strand_p(i, fx._t)
			var way := fx._path(i, fx.tail_p(i, h, fx.tail_t()), h, fx.BODY_SEGS, h)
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


## 목과 꼬리 풀림은 무는 용이 모이는 몫(q)대로만 바뀐다: 모이기 전 꽈배기 용은 그대로, 툭 바뀌는 틀이 없다 (38).
func test_the_look_turns_with_the_gather() -> void:
	var b := YiBraidData.get_default()
	for v in [0.0, 0.2, 0.8, 1.0]:
		assert_float(YiBiteLook.neck(b, 0.0, v)).is_equal(1.0)
		assert_float(YiBiteLook.tail(b, 0.0, v)).is_equal(1.0)
	assert_float(YiBiteLook.neck(b, 1.0, 1.0)).is_equal_approx(b.bite_neck, 0.001)
	assert_float(YiBiteLook.neck(b, 1.0, 0.4)).is_equal(1.0)  # 몸 굵기는 그대로
	assert_float(YiBiteLook.tail(b, 1.0, 0.0)).is_equal(0.0)
	assert_float(YiBiteLook.tail(b, 1.0, 1.0)).is_equal(1.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ink_stroke.gdshader")
	var was := 0.0
	for k in 13:
		YiBiteLook.loosen(m, k / 12.0)
		var now: float = m.get_shader_parameter("tail_loose")
		assert_float(now - was).is_between(0.0, 0.15)
		was = now
	assert_float(was).is_equal(1.0)


## 모이지 않는 용(완성·부서지는 용)은 꼬리가 풀리지 않는다.
func test_only_the_biting_dragon_loosens() -> void:
	for bites: bool in [false, true]:
		var fx := _braid(3, Vector2.UP)
		add_child(fx)
		fx.set_process(false)
		StrokeReveal.attach(fx)
		assert_object(fx.material).is_instanceof(ShaderMaterial)
		fx.paint_palette()
		fx._t = fx.last_bite()
		if bites:
			fx.gather(Vector2(40, -190), BODY, HaeryongForms.BITE_AT)
			fx._t = fx.hit_at
		fx._process(0.0)
		var k: Variant = (fx.material as ShaderMaterial).get_shader_parameter("tail_loose")
		assert_float(float(k) if k != null else 0.0).is_equal(1.0 if bites else 0.0)
