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
