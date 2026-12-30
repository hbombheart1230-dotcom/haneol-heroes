extends CardsV4Rig
## 들렸다 앉는 땅 (37, GwLiftPlan · GwLiftedGround: 번지는 땅, 완성 솟는 땅. 짝패는 test_pair_ground): 바닥에 그려진 금 조각이 그대로, 가운데서 바깥으로 들리고 바깥부터 앉는다. 피해가 지나는 때 가장 높고, 맞는 끝을 넘지 않고, 옥새가 누른 땅은 그대로다.

const REACH := 330.0
const TIME := 0.7


func _plan(side: float, mark: float, high: Vector2 = GwLiftPlan.SPREAD) -> GwLiftPlan:
	var p := GwLiftPlan.new(REACH, TIME, Rect2(-side * 0.5, -side * 0.5, side, side), mark, high)
	while p.step():
		pass
	p.bake()
	return p


func test_pieces_rise_outward_with_the_damage_and_settle_from_the_outside() -> void:
	var low := []
	var tall := []
	for side: float in [0.0, 182.0, 320.0]:
		for n in 10:
			var pieces := _plan(side, n / 10.0 + 0.01).pieces
			assert_int(pieces.size()).is_between(12, 60)
			for p in pieces:
				var far := p.at.length() / REACH
				assert_float(p.when).is_equal_approx(maxf(TIME * far - GwLiftPlan.RISE, 0.0), 0.001)  # 피해가 지날 때 정점
				assert_float(p.fall).is_greater(TIME * far + 0.01)  # 피해가 지난 뒤에 앉는다
				assert_float(p.when).is_less(GwLiftPlan.LATE)
				assert_float(p.high).is_between(20.0, GwLiftPlan.TOP)
				for v in p.shape:
					assert_float(v.length()).is_less_equal(REACH)
			var near := pieces.filter(func(p: GwLiftPlan.Piece) -> bool: return p.at.length() < REACH * 0.62)
			var out := pieces.filter(func(p: GwLiftPlan.Piece) -> bool: return p.at.length() > REACH * 0.75)
			if near.is_empty() or out.is_empty():
				continue
			assert_float(_mean(near, "fall")).is_greater(_mean(out, "fall"))
			assert_float(_mean(near, "when")).is_less(_mean(out, "when"))
			low += near
			tall += out
	assert_float(_mean(low, "high")).is_less(_mean(tall, "high") - 5.0)  # 조각마다 높이는 들쭉날쭉하되 바깥이 높다


func _mean(some: Array, key: String) -> float:
	return some.reduce(func(sum: float, p: GwLiftPlan.Piece) -> float: return sum + (p.get(key) as float), 0.0) / some.size()


func test_the_outer_edge_is_higher_and_the_sealed_ground_stays() -> void:
	for n in 10:
		for p in _plan(320.0, n / 10.0 + 0.01).pieces:
			assert_float(p.lift(p.at + p.way * p.size)).is_equal_approx(1.0, 0.001)
			assert_float(p.lift(p.at - p.way * p.size)).is_between(0.2, 0.7)
			assert_bool(Rect2(-125, -125, 250, 250).has_point(p.at)).is_false()


## 셰이더가 같은 수를 쓴다.
func test_the_shader_knows_the_same_times() -> void:
	var code := GwLiftedGround.SHADER.code
	for bit: String in ["LATE = %.1f;" % GwLiftPlan.LATE, "TOP = %.1f;" % GwLiftPlan.TOP, "RISE = %.2f;" % GwLiftPlan.RISE, "DROP = %.2f;" % GwLiftPlan.DROP, "SEEP = %.2f;" % GwLiftedGround.FADE]:
		assert_bool(code.contains(bit)).override_failure_message(bit).is_true()


## 번지는 땅과 완성: 들리는 틀에 셈이 몰리지 않고, 한 번 들렸다 걷히고, 구역을 넘으면 함께 걷힌다. 걷히는 때는 36판만큼.
func test_both_forms_lift_once_and_go_away() -> void:
	SkillGrowthData.mode = 0
	for card: StringName in [&"conq_spread", &"major_restamp"]:
		var c := _build(GW, {&"conq_power": 3, &"conq_wide": 3, card: 1}).hero.kit.counter as ConquerorSkill
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		ctx.skill = c
		var ground := GwQuakeGround.stamp(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px, 1.0, 2)
		var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
		while run.left > 0.07:  # 들리기 몇 틀 앞에 다 짜여 있다 (30틀 기기에서도)
			run.tick(1.0 / 30.0)
		assert_bool(run._begun).is_false()
		assert_bool(run._plan.step()).override_failure_message(card).is_false()
		while run.left > -0.05:
			run.tick(1.0 / 60.0)
		var fx := run._wave
		assert_object(fx).is_not_null()
		assert_object((fx.get_child(0) as MeshInstance2D).mesh).is_same(run._plan.mesh)
		assert_int(ctx.fx.find_children("*", "GwLiftedGround", true, false).size()).is_equal(1)
		assert_float(run._plan.settled()).is_less(run.time + 0.32)
		assert_float(fx.life).is_less(run.time + 0.55)
		var next := GwLiftedGround.raise(ctx, ground, GwLiftPlan.new(ground.reach, run.time, Rect2(), ground.mark))  # 다시 들면 앞의 것은 비킨다
		assert_bool(fx.is_queued_for_deletion()).is_true()
		run._wave = next
		assert_bool(run.cancel()).is_true()
		assert_bool(next.is_queued_for_deletion()).is_true()


## 완성은 번지는 땅보다 낮게 들린다.
func test_the_full_form_lifts_lower() -> void:
	for n in 6:
		var mark := n / 6.0 + 0.01
		assert_float(_mean(_plan(182.0, mark, GwLiftPlan.FULL).pieces, "high")).is_less(_mean(_plan(182.0, mark).pieces, "high") * 0.9)


## 바닥에 놓인 것(불, 단지, 화약통)을 덮을 조각은 안 들린다: 그 조각의 면만 그물에서 빠진다.
func test_nothing_on_the_ground_is_covered() -> void:
	var whole := _plan(182.0, 0.31)
	var jar := Rect2(-20.0, 190.0, 40.0, 50.0)
	var bare := GwLiftPlan.new(REACH, TIME, Rect2(-91, -91, 182, 182), 0.31)
	while bare.step():
		pass
	bare.bake([jar] as Array[Rect2])
	assert_int(_faces(bare.mesh)).is_less(_faces(whole.mesh))
	var arr := bare.mesh.surface_get_arrays(0)
	for i: int in arr[Mesh.ARRAY_INDEX]:
		var p: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
		var kind: float = arr[Mesh.ARRAY_COLOR][i].b
		if kind > 0.9:
			assert_bool(jar.grow(-6.0).has_point(Vector2(p.x, p.y))).is_false()
	var full := GwLiftPlan.new(REACH, TIME, Rect2(-91, -91, 182, 182), 0.31)
	while full.step():
		pass
	full.bake([Rect2(-400, -400, 800, 800)] as Array[Rect2])
	assert_object(full.mesh).is_null()


func _faces(m: ArrayMesh) -> int:
	return (m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3


## 무대에 놓인 것을 찾는다: 단지, 떨어진 탕약, 타는 풀 칸 (안 타는 칸은 아니다).
func test_the_ground_things_are_found() -> void:
	var main := auto_free(Node2D.new()) as Node2D
	var field := BreakableField.new()
	field.name = "Breakables"
	field.set_physics_process(false)
	field.data = BreakableData.new()
	field.potions.append({"pos": Vector2(50, 60), "age": 0.0, "tier": 0})
	main.add_child(field)
	assert_int(GroundThings.in_area(main, Rect2(0, 0, 100, 100)).size()).is_equal(1)
	assert_array(GroundThings.in_area(main, Rect2(400, 400, 100, 100))).is_empty()
	var d := FireData.new()
	d.patches = PackedVector3Array([Vector3(0, 0, 200)])
	var fire := auto_free(GrassFire.new(d)) as GrassFire
	var out: Array[Rect2] = []
	GroundThings._hazard(fire, out)
	assert_array(out).is_empty()
	fire.grid.ignite(Vector2.ZERO, d.cell)
	GroundThings._hazard(fire, out)
	assert_int(out.size()).is_equal(fire.grid.burning)
	assert_int(out.size()).is_greater(0)


## 무너지는 땅: 치는 땅 (가운데에서 250, 친 자리에서 REACH 안)이 15% 안에서 들린다 — 안 들린 땅 위의 적이 맞거나, 들린 땅 위의 적이 안 맞지 않게 (메인 12-30).
func test_the_slab_is_as_wide_as_the_hit() -> void:
	const JUDGED := 250.0
	for hit: Vector2 in [Vector2(-110, 40), Vector2.ZERO, Vector2(0, 200), Vector2(150, -150)]:
		for s in 4:
			var slab := GwLiftSlab.new(JUDGED + 20.0, 0.13 + 0.23 * s)
			slab.aim(hit, BrokenGround.plan(JUDGED, hit))
			while slab.step():
				pass
			slab.bake()
			var off := 0
			for x in range(-340, 341, 40):
				for y in range(-340, 341, 40):
					var at := Vector2(x, y)
					var far := maxf(at.length() / JUDGED, at.distance_to(hit) / BrokenGround.REACH)  # 1 = 치는 땅의 끝
					if far < 0.85 or far > 1.15:
						off += int(Geometry2D.is_point_in_polygon(at, slab.shape) != (far < 1.0))
			assert_int(off).override_failure_message("친 자리 %s: %d곳이 어긋난다" % [hit, off]).is_equal(0)


## 못 피한 물건은 덮이지 않고 들린 땅 위에 선다: 밑동이 땅 안이면 함께 오르내리고, 가장자리에 걸치면 제자리, 멀면 안 그린다 (메인 12-30, 노량 큰북).
func test_things_stand_on_the_slab() -> void:
	var slab := GwLiftSlab.new(270.0, 0.31)
	slab.aim(Vector2.ZERO, BrokenGround.plan(250.0, Vector2.ZERO))
	while slab.step():
		pass
	slab.bake()
	var on := auto_free(GwSlabThings.new(slab)) as GwSlabThings
	var tex := PlaceholderTexture2D.new()
	for foot: Vector2 in [Vector2(40, 60), Vector2(235, 0), Vector2(900, 0)]:
		on.put(tex, StageProps.picture_rect(foot, Vector2(100, 120)), 1.0, foot)
	assert_int(on._items.size()).is_equal(2)
	on.tick(0.2)
	assert_float(on.lift(on._items[0])).is_equal_approx(slab.height(Vector2(40, 60), 0.2), 0.01)
	assert_float(on.lift(on._items[0])).is_greater(80.0)
	assert_float(on.lift(on._items[1])).is_equal(0.0)
	on.tick(BrokenGround.DOWN_AT)
	assert_float(on.lift(on._items[0])).is_equal(0.0)
	assert_float(on.shadow()).is_equal(1.0)
	on.tick(BrokenGround.DOWN_AT + GwLiftSlab.FADE)
	assert_float(on.shadow()).is_equal_approx(0.0, 0.001)
	var code: String = load("res://shaders/gw_lifted_slab.gdshader").code
	assert_bool(code.contains("smoothstep(%s, SEEP" % GwSlabThings.SEEP)).is_true()


## 무대에서 찾은 단지는 땅 가운데에서의 자리로 옮겨 그리고, 깨지면 바로 뺀다.
func test_a_jar_on_the_slab_is_found_and_gone_when_broken() -> void:
	var main := auto_free(Node2D.new()) as Node2D
	var field := BreakableField.new()
	field.name = "Breakables"
	field.set_physics_process(false)
	field.data = BreakableData.new()
	field.data.texture = PlaceholderTexture2D.new()
	var center := Vector2(1000, -400)
	field.jars = PackedVector2Array([center + Vector2(30, 80), center + Vector2(900, 0)])
	main.add_child(field)
	var slab := GwLiftSlab.new(270.0, 0.31)
	slab.aim(Vector2.ZERO, BrokenGround.plan(250.0, Vector2.ZERO))
	while slab.step():
		pass
	slab.bake()
	var on := auto_free(GwSlabThings.new(slab)) as GwSlabThings
	on.gather(main, center)
	assert_int(on._items.size()).is_equal(1)
	assert_vector(on._items[0][3]).is_equal(Vector2(30, 80))
	assert_bool(on._items[0][4]).is_true()
	assert_bool(on._items[0][5].call()).is_true()
	var ground := auto_free(GwQuakeGround.new()) as GwQuakeGround
	ground.center = center
	ground.reach = 270.0
	ground._dress(0)
	ground.pass_under(GroundThings.pictures(main))
	assert_int(ground._over.size()).is_equal(1)  # 금도 그 단지 밑으로 지난다
	var fx := Node2D.new()
	main.add_child(fx)
	add_child(main)
	var plain := GwQuakeGround.stamp(fx, center, 270.0, 1.0, 0)  # 짝패 없는 보통 정복자도
	assert_int(plain._over.size()).is_equal(1)
	var box: Vector4 = ground.material.get_shader_parameter("over_box")[0]
	var r := (GroundThings.pictures(main)[0][1] as Rect2)
	assert_vector(Vector2(box.x, box.y) + center).is_equal_approx(r.position, Vector2.ONE * 0.01)
	assert_vector(Vector2(box.z, box.w)).is_equal_approx(r.size, Vector2.ONE * 0.01)
	field.jars.remove_at(0)
	assert_bool(on._items[0][5].call()).is_false()
	ground._pass()
	assert_float((ground.material.get_shader_parameter("over_box")[0] as Vector4).z).is_equal(0.0)


## 하늘이 어두우면(기 모으기, 대장 필살) 들린 땅과 물건도 그만큼 어둡다: 둘레보다 환하게 뜨지 않는다 (메인 12-30).
func test_the_lifted_ground_darkens_with_the_sky() -> void:
	assert_float(GwLiftedGround.sky(null, get_tree())).is_equal(0.0)
	var night := auto_free(BossPilsalSky.new()) as BossPilsalSky
	night.data = BossPilsalLookData.data()
	night.set_process(false)
	night.sky_a = 0.5
	night.add_to_group(BossPilsalSky.GROUP)
	add_child(night)
	assert_float(GwLiftedGround.sky(null, get_tree())).is_equal_approx(0.5 * GwLiftedGround.INK, 0.001)
	var g := auto_free(GwLiftedGround._make(_plan(0.0, 0.31))) as GwLiftedGround
	g._things = GwSlabThings.new(null)
	g.add_child(g._things)
	add_child(g)
	g._dim()
	assert_float(g._mat.get_shader_parameter("sky")).is_equal_approx(0.5 * GwLiftedGround.INK, 0.001)
	assert_float(g._things.tint([null, Rect2(), 1.0, Vector2.ZERO, true, Callable()]).r).is_equal_approx(1.0 - 0.5 * GwLiftedGround.INK, 0.01)
	assert_float(g._things.tint([null, Rect2(), 1.0, Vector2.ZERO, true, func() -> bool: return true]).r).is_equal(1.0)  # 단지는 하늘 위
