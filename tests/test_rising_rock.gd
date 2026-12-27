extends CardsV4Rig
## 뇌진격 몰아치기 '솟는 바위' (32): 금이 가장 센 적에게 모여 갈라진 판이 한 번 솟는다. 그 적만 한 번 더 맞고, 완성의 이어 솟는 땅은 그림만 남는다.

const DT := 1.0 / 60.0
const CARDS := {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1, &"quake_rock": 1}


func _run(foes: Array, cancel_at: float = INF) -> Dictionary:
	var rb := _build(GW, CARDS)
	var q := rb.hero.kit.tap as QuakeSkill
	var made: Array[Enemy] = []
	for f in foes:
		made.append(_foe(f[0], f[1]))
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = q
	var run := RisingRockRun.new(q, ctx, Vector2.ZERO)
	var t := 0.0
	var first := -1.0
	while not run.finished and t < 3.0:
		t += DT
		if t >= cancel_at:
			run.cancel()
		run.tick(DT)
		if first < 0.0 and made.any(func(e: Enemy) -> bool: return int(e.get_meta(&"n")) > 0):
			first = t
	return {"q": q, "foes": made, "run": run, "first": first}


func test_only_the_strongest_is_hit_once() -> void:
	var r := _run([[Vector2(60, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, 80), MID], [Vector2(0, -80), HEAVY]])
	var q: QuakeSkill = r.q
	assert_array(r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([0, 1, 0, 0])
	assert_int(int(r.foes[1].get_meta(&"raw"))).is_equal(roundi(q.damage * q.rock_ratio))
	assert_float(r.first).is_equal_approx(q.aftershock_delay + q.gather_time, 0.05)  # 금이 다 모인 때


func test_rank_order() -> void:
	_build(GW)
	var soldier := _foe(Vector2.ZERO, SOLDIER)
	var elite := _foe(Vector2.ZERO, preload("res://data/enemies/elite_warrior.tres"))
	var boss := _foe(Vector2.ZERO, BOSS)
	assert_object(StrongestFoe.of([soldier, boss, elite] as Array[Enemy])).is_same(boss)
	assert_object(StrongestFoe.of([soldier, elite] as Array[Enemy])).is_same(elite)
	var worn := _foe(Vector2.ZERO, SOLDIER)
	worn.health.current = 10
	assert_object(StrongestFoe.of([worn, soldier] as Array[Enemy])).is_same(soldier)
	var lone := _foe(Vector2(500, 0), SOLDIER)
	lone.health.current = lone.health.max * 5
	assert_object(StrongestFoe.of([lone, worn, soldier] as Array[Enemy])).is_same(soldier)  # 졸병뿐이면 빽빽한 자리
	assert_object(StrongestFoe.of([] as Array[Enemy])).is_null()


func test_heavy_troops_beat_soldiers_and_props_are_skipped() -> void:
	_build(GW)
	var foes: Array[Enemy] = [_foe(Vector2.ZERO, SOLDIER), _foe(Vector2(20, 0), SOLDIER), _foe(Vector2(300, 0), HEAVY)]
	assert_object(StrongestFoe.of(foes)).is_same(foes[2])
	foes[2].data = foes[2].data.duplicate()
	foes[2].data.auto_target = false  # 목책
	assert_object(StrongestFoe.of(foes)).is_not_same(foes[2])


## 고른 적이 솟기 전에 쓰러지면 다음으로 센 적에게 옮겨 솟고, 다 쓰러지면 솟지 않는다 (검토 12-26).
func test_target_dying_first_moves_the_rock() -> void:
	for all in [false, true]:
		enemies.clear()
		var rb := _build(GW, CARDS)
		var q := rb.hero.kit.tap as QuakeSkill
		var boss := _foe(Vector2(90, 0), BOSS)
		var mid := _foe(Vector2(-90, 0), MID)
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		ctx.skill = q
		var run := RisingRockRun.new(q, ctx, Vector2.ZERO)
		var t := 0.0
		var killed := false
		var hits := -1
		while not run.finished and t < 3.0:
			t += DT
			if not killed and t > q.aftershock_delay + q.gather_time * 0.7:
				killed = true
				assert_object(run.foe).is_same(boss)
				hits = int(boss.get_meta(&"n"))
				enemies.erase(boss)
				boss.free()  # 죽는 동작이 없는 적은 바로 지워진다
				if all:
					mid.health.current = 0
			run.tick(DT)
		assert_int(hits).is_equal(0)
		assert_int(int(mid.get_meta(&"n"))).is_equal(0 if all else 1)
		assert_bool(run.fx == null).is_equal(all)
		if not all:
			assert_object(run.fx.foe).is_same(mid)


## 모이는 사이 뛰어 나간 대장은 빗나가고, 바위는 그 자리에 솟는다.
func test_leaving_the_spot_is_a_miss() -> void:
	enemies.clear()
	var q := _build(GW, CARDS).hero.kit.tap as QuakeSkill
	var boss := _foe(Vector2(90, 0), BOSS)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = q
	var run := RisingRockRun.new(q, ctx, Vector2.ZERO)
	var t := 0.0
	while not run.finished and t < 3.0:
		t += DT
		if run.foe:
			boss.global_position = Vector2(-150, 60)
		run.tick(DT)
	assert_int(int(boss.get_meta(&"n"))).is_equal(0)
	assert_vector(run.spot).is_equal(Vector2(90, 0))


func test_cast_adds_the_rock_to_the_heave_picture() -> void:
	var rb := _build(GW, CARDS)
	_foe(Vector2(80, 0), BOSS)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = rb.hero.kit.tap
	var run := (rb.hero.kit.tap as QuakeSkill)._strike_now(ctx) as RisingRockRun
	assert_object(run).is_not_null()
	assert_object(run.quake).is_not_null()
	assert_float(run.quake._heave_at).is_equal_approx((rb.hero.kit.tap as QuakeSkill).aftershock_delay, 0.02)  # 완성처럼 땅이 한 번 더 솟는다 (그림)
	run.cancel()
	assert_float(run.quake._heave_at).is_equal(INF)


func test_no_foe_no_rock_and_cancel_hits_nobody() -> void:
	var r := _run([])
	assert_object(r.run.fx).is_null()
	assert_bool(r.run.finished).is_true()
	enemies.clear()
	r = _run([[Vector2(60, 0), BOSS]], 0.35)
	assert_int(int(r.foes[0].get_meta(&"n"))).is_equal(0)
	assert_bool(r.run.cancelled).is_true()


## 금은 바깥 끝에서 떠나 발밑에서 끝나고, 토막 금은 없다. 조각 셋씩 몸의 양옆 바깥에서 (높은 무더기는 영웅 반대쪽) 바깥 변이 들리고, 0.48초 안에 끝난다.
func test_shape() -> void:
	var at := Vector2(90, 30)
	var tips := PackedVector2Array([Vector2(180, 0), Vector2(0, 180), Vector2(-180, 0), Vector2(0, -180)])
	var paths := RisingRockFx.plan(at, Vector2.ZERO, 180.0, tips, 7)
	assert_int(paths.size()).is_greater_equal(4)
	for p in paths:
		assert_vector(p[p.size() - 1]).is_equal_approx(Vector2.ZERO, Vector2(0.1, 0.1))
		assert_float(p[0].length()).is_greater(180.0 * 0.4)
	var body := 200.0 * RisingRockFx.BODY
	var plates := RisingRockFx.slabs(200.0)
	assert_int(plates.size()).is_equal(RisingRockFx.SLABS.size())
	assert_float(plates[0].at.x * plates[1].at.x).is_less(0.0)  # 왼쪽과 오른쪽
	var far := Vector2.ZERO  # [왼쪽, 오른쪽] 끝
	for p in plates:
		for v in p.shape:
			far = Vector2(maxf(far.x, -v.x), maxf(far.y, v.x))
		var lifts := Array(p.shape).map(p.tilt)
		assert_float(lifts.min()).is_less(0.35)  # 뒤쪽은 땅에 물리고
		assert_float(lifts.max()).is_greater(0.9)  # 바깥 변이 든다
	for end: float in [far.x, far.y]:
		assert_float(end).is_between(body + 25.0, body + 70.0)  # 몸 밖으로 보이고 멀리 떨어지지 않는다
	assert_float(plates[0].at.x).is_greater(0.0)  # 큰 판은 영웅 반대쪽에
	assert_float(RisingRockFx.slabs(200.0, INF, -1.0)[0].at.x).is_less(0.0)
	# 졸병·중장에게도 키는 대장의 0.8배 아래로 안 줄고, 바닥에서는 옆으로 맞는 자리를 안 넘는다
	var boss_size := _size_of(RisingRockFx.slabs(RisingRockFx.MOST))
	for small: Array in [[145.0, 80.0], [150.0, 90.0]]:
		var got := RisingRockFx.slabs(small[0], small[1])
		assert_float(_size_of(got).x).is_greater_equal((float(small[1]) - RisingRockFx.INNER) * 0.75)  # 제 쪽 자리(가운데 INNER ~ 맞는 자리)를 거의 채운다
		assert_float(_size_of(got).y).is_greater_equal(boss_size.y * 0.799)
		for p in got:
			for v in p.shape:
				assert_float(absf(v.x)).is_less_equal(float(small[1]) + 0.1)
				assert_float(v.x * signf(p.way.x)).is_greater_equal(RisingRockFx.INNER - 0.01)  # 가운데를 넘은 귀퉁이는 찢어진다
	var fx: RisingRockFx = auto_free(RisingRockFx.new())
	assert_float(fx.life() - fx.gather).is_less_equal(0.4801)
	assert_float(RisingRockFx.STAND).is_greater_equal(0.25)  # 가장 큰 순간이 읽힐 만큼 선다


## [양옆 무더기 가운데 좁은 쪽의 폭, 가장 높은 높이].
func _size_of(plates: Array[BrokenGround.Plate]) -> Vector2:
	var out := Vector2(INF, 0.0)
	for way: float in [-1.0, 1.0]:
		var xs := []
		for p in plates:
			if p.at.x * way > 0.0:
				xs.append_array(Array(p.shape).map(func(v: Vector2) -> float: return v.x))
				out.y = maxf(out.y, p.high)
		out.x = minf(out.x, xs.max() - xs.min())
	return out
