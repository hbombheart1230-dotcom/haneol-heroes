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


## 금은 바깥 끝에서 떠나 발밑에서 끝나고, 토막 금은 없다. 0.48초 안에 끝난다.
func test_cracks_run_to_the_feet() -> void:
	var at := Vector2(90, 30)
	var tips := PackedVector2Array([Vector2(180, 0), Vector2(0, 180), Vector2(-180, 0), Vector2(0, -180)])
	var paths := RisingRockFx.plan(at, Vector2.ZERO, 180.0, tips, 7)
	assert_int(paths.size()).is_greater_equal(4)
	for p in paths:
		assert_vector(p[p.size() - 1]).is_equal_approx(Vector2.ZERO, Vector2(0.1, 0.1))
		assert_float(p[0].length()).is_greater(180.0 * 0.4)
	var fx: RisingRockFx = auto_free(RisingRockFx.new())
	assert_float(fx.life() - fx.gather).is_less_equal(0.4801)
	assert_float(RisingRockFx.STAND).is_greater_equal(0.25)  # 가장 큰 순간이 읽힐 만큼 선다


## 바위 (33): 높이가 다른 쐐기들이 발밑에서 부챗살로. 밑이 넓고 위가 좁고, 밑동은 맞는 자리 안, 졸병·중장에게도 키가 대장의 0.8배, 큰 조각은 영웅 반대쪽.
func test_shards_are_wedges_that_fan_out() -> void:
	var tall := RisingRockMesh.shards(RisingRockMesh.MOST)[0].high
	for c: Array in [[210.0, 140.0, 1.0], [150.0, 90.0, -1.0], [145.0, 80.0, 1.0], [95.0, 70.0, 1.0]]:
		for run in 60:
			var got := RisingRockMesh.shards(c[0], c[1], c[2], run)
			assert_int(got.size()).is_equal(RisingRockMesh.SHARDS.size())
			assert_float(got[0].high).is_greater_equal(tall * 0.799)
			var heights := {}
			var out := Vector2.ZERO  # [왼쪽, 오른쪽] 끝
			var feet := Vector2.ZERO
			for s in got:
				heights[roundi(s.high)] = true
				var foot := absf(s.pts[RisingRockMesh.RIM].x - s.pts[0].x)
				assert_float(absf(s.pts[6].x - s.pts[4].x)).is_less(foot * 0.6)  # 위가 좁다
				for i in [0, RisingRockMesh.RIM]:
					assert_float(absf(s.pts[i].x)).is_less_equal(float(c[1]) + 0.1)
					feet = Vector2(maxf(feet.x, -s.pts[i].x), maxf(feet.y, s.pts[i].x))
				for p in s.pts:
					out = Vector2(maxf(out.x, -p.x), maxf(out.y, p.x))
				for f in RisingRockMesh.FACES.size():
					var face := RisingRockMesh.face(s, f)
					assert_int(Geometry2D.triangulate_polygon(face).size()).is_equal((face.size() - 2) * 3)  # 꼬인 면은 구멍이 난다
			assert_int(heights.size()).is_equal(got.size())
			assert_float(out.x).is_greater(feet.x + 5.0)  # 양쪽으로 벌어진다
			assert_float(out.y).is_greater(feet.y + 5.0)
			assert_float(got[0].pts[5].x * float(c[2])).is_greater(0.0)


## 솟는 동안만 맞은 몸을 받쳐 올린다. 그림만이라 자리는 그대로이고, 끝나거나 치워지면 남지 않는다.
func test_the_rock_carries_the_body_only_while_it_stands() -> void:
	assert_float(RisingRockFx.lift(0.0)).is_equal(0.0)
	assert_float(RisingRockFx.lift(RisingRockFx.UP)).is_equal_approx(1.0, 0.001)
	assert_float(RisingRockFx.lift(RisingRockFx.UP + RisingRockFx.STAND + RisingRockFx.DROP)).is_equal_approx(0.0, 0.001)
	var e := _foe(Vector2(60, 0), BOSS)
	var at := e.global_position
	var fx := RisingRockFx.new()
	fx.foe = e
	fx.hold = 100.0
	add_child(fx)
	fx.global_position = at
	fx._push(12.0)
	assert_float(RisingRockFx.raised(e)).is_equal(12.0)
	assert_vector(e.global_position).is_equal(at)
	fx.global_position = at + Vector2(400, 0)  # 비켜 나간 적
	fx._push(12.0)
	assert_float(RisingRockFx.raised(e)).is_equal(0.0)
	fx.global_position = at
	fx._push(12.0)
	var late := RisingRockFx.new()  # 겹쳐 모여드는 다른 바위는 제가 안 든 몸을 내리지 않는다
	late.foe = e
	add_child(late)
	late._push(0.0)
	late.free()
	assert_float(RisingRockFx.raised(e)).is_equal(12.0)
	fx.free()
	assert_float(RisingRockFx.raised(e)).is_equal(0.0)


## 솟은 바위 위에서 쓰러져도 몸이 뜬 채 굳지 않는다.
func test_a_foe_that_dies_on_the_rock_is_set_down() -> void:
	var e := _foe(Vector2(60, 0), BOSS)
	if e.sprite == null:
		e.sprite = AnimatedSprite2D.new()
		e.add_child(e.sprite)
	var fx: RisingRockFx = auto_free(RisingRockFx.new())
	fx.foe = e
	fx.hold = 100.0
	add_child(fx)
	fx.global_position = e.global_position
	fx._push(12.0)
	var y := e.sprite.position.y
	e.health.current = 0
	fx._push(12.0)
	assert_float(e.sprite.position.y).is_equal_approx(y + 12.0, 0.01)
	fx._push(12.0)  # 한 번만
	assert_float(e.sprite.position.y).is_equal_approx(y + 12.0, 0.01)
	assert_float(RisingRockFx.raised(e)).is_equal(0.0)


## 바위 앞의 흙먼지만 옅어지고 먼 데 것은 그대로다.
func test_only_the_dust_by_the_rock_thins() -> void:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var made: Array[AirSlamFx] = []
	for x: float in [50.0, 400.0]:
		var fx := AirSlamFx.new()
		fx.data = AirJuggleData.get_default()
		fx._marks.append([Vector2(x, 0.0), 0.0, 0.0, false])
		fx._marks.append([Vector2(x, 0.0), 90.0, 0.0, true])
		world.add_child(fx)
		made.append(fx)
	var rock := RisingRockFx.new()
	rock.data = EarthCrackData.new()
	rock.hold = 90.0
	rock.gather = 0.01
	rock._slabs = auto_free(RisingRockSlab.new())  # 이미 솟아 있다: 뒤에 난 먼지도 걷는다
	rock._t = 0.02
	world.add_child(rock)
	for i in 2:  # 두 번 걸러도 한 번만 옅어진다
		rock._process(0.01)
	assert_float(made[0]._marks[0][4]).is_equal_approx(RisingRockFx.THIN, 0.01)
	assert_int(made[0]._marks[1].size()).is_equal(4)  # 흙기둥은 그대로
	assert_int(made[1]._marks[0].size()).is_equal(4)  # 먼 데 먼지도 그대로


## 그물이 실제로 만들어진다: 조각마다 면·먹금·테, 번호는 모두 있는 점.
func test_the_mesh_builds() -> void:
	for side: float in [1.0, -1.0]:
		var arr := RisingRockMesh.mesh(RisingRockMesh.shards(150.0, 90.0, side, 3)).surface_get_arrays(0)
		var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		assert_int(idx.size()).is_greater(RisingRockMesh.SHARDS.size() * (6 + 4 + 4) * 3)
		assert_bool(Array(idx).all(func(i: int) -> bool: return i < n)).is_true()


## 발밑의 큰 바위가 먼저, 둘레 두 곳의 작은 바위가 한 박자씩 뒤에 솟는다. 큰 바위가 가장 크고, 다 같이 떨어지기 전에 모두 다 솟는다.
func test_two_small_rocks_follow_around_the_big_one() -> void:
	for side: float in [1.0, -1.0]:
		for run in 40:
			var got := RisingRockMesh.around(210.0, 90.0 / RisingRockFx.BIG, side, run)
			var starts := {}
			var tall := {}
			for s in got:
				starts[s.start] = true
				tall[s.start] = maxf(tall.get(s.start, 0.0), s.high)
				assert_float(s.high).is_less_equal(RisingRockSlab.TOP)  # 그물의 높이 칸
				for i in s.pts.size():  # 곁의 바위도 밑동은 맞는 자리 안
					if s.start > 0.0 and RisingRockMesh.SHAPE[i].y <= 0.0:
						assert_float(s.pts[i].length()).is_less_equal(90.0 / RisingRockFx.BIG + 0.1)
				for f in RisingRockMesh.FACES.size():
					var face := RisingRockMesh.face(s, f)
					assert_int(Geometry2D.triangulate_polygon(face).size()).is_equal((face.size() - 2) * 3)
			assert_int(starts.size()).is_equal(3)
			for s in got:  # 곁의 바위는 밑동을 두고 꼭대기가 바깥으로 눕는다
				if s.start > 0.0:
					var top := Vector2(0, INF)
					var foot := 0.0
					for i in s.pts.size():
						top = s.pts[i] if s.pts[i].y < top.y else top
						foot += s.pts[i].x / 3.0 if RisingRockMesh.SHAPE[i].y <= 0.0 else 0.0
					assert_float(top.x * signf(foot)).is_greater(absf(foot))
			for at: float in tall:
				if at > 0.0:
					assert_float(tall[at]).is_less(tall[0.0] * 0.7)
					assert_float(at + RisingRockFx.UP).is_less(RisingRockFx.UP + RisingRockFx.STAND)
