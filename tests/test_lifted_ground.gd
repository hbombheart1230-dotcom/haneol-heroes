extends CardsV4Rig
## 번지는 땅 (37, GwLiftedGround): 바닥에 그려진 금 조각이 그대로, 가운데서 바깥으로 들리고 바깥부터 앉는다. 피해가 지나는 때 가장 높고, 맞는 끝을 넘지 않고, 옥새가 누른 땅은 그대로다.

const REACH := 330.0
const TIME := 0.7


func _plan(side: float, mark: float) -> GwLiftedGround.Plan:
	var p := GwLiftedGround.Plan.new(REACH, TIME, Rect2(-side * 0.5, -side * 0.5, side, side), mark)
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
				assert_float(p.when).is_equal_approx(maxf(TIME * far - GwLiftedGround.RISE, 0.0), 0.001)  # 피해가 지날 때 정점
				assert_float(p.fall).is_greater(TIME)  # 물결이 다 간 뒤에 앉는다
				assert_float(p.when).is_less(GwLiftedGround.LATE)
				assert_float(p.high).is_between(20.0, GwLiftedGround.TOP)
				for v in p.shape:
					assert_float(v.length()).is_less_equal(REACH)
			var near := pieces.filter(func(p: GwLiftedGround.Piece) -> bool: return p.at.length() < REACH * 0.62)
			var out := pieces.filter(func(p: GwLiftedGround.Piece) -> bool: return p.at.length() > REACH * 0.75)
			if near.is_empty() or out.is_empty():
				continue
			assert_float(_mean(near, "fall")).is_greater(_mean(out, "fall"))
			assert_float(_mean(near, "when")).is_less(_mean(out, "when"))
			low += near
			tall += out
	assert_float(_mean(low, "high")).is_less(_mean(tall, "high") - 5.0)  # 조각마다 높이는 들쭉날쭉하되 바깥이 높다


func _mean(some: Array, key: String) -> float:
	return some.reduce(func(sum: float, p: GwLiftedGround.Piece) -> float: return sum + (p.get(key) as float), 0.0) / some.size()


func test_the_outer_edge_is_higher_and_the_sealed_ground_stays() -> void:
	for n in 10:
		for p in _plan(320.0, n / 10.0 + 0.01).pieces:
			assert_float(p.lift(p.at + p.way * p.size)).is_equal_approx(1.0, 0.001)
			assert_float(p.lift(p.at - p.way * p.size)).is_between(0.2, 0.7)
			assert_bool(Rect2(-125, -125, 250, 250).has_point(p.at)).is_false()


## 셰이더가 같은 수를 쓴다.
func test_the_shader_knows_the_same_times() -> void:
	var code := GwLiftedGround.SHADER.code
	for bit: String in ["LATE = %.1f;" % GwLiftedGround.LATE, "TOP = %.1f;" % GwLiftedGround.TOP, "RISE = %.2f;" % GwLiftedGround.RISE, "DROP = %.1f;" % GwLiftedGround.DROP]:
		assert_bool(code.contains(bit)).override_failure_message(bit).is_true()


func test_the_spread_lifts_once_and_goes_away() -> void:
	SkillGrowthData.mode = 0
	var c := _build(GW, {&"conq_power": 3, &"conq_wide": 3, &"conq_spread": 1}).hero.kit.counter as ConquerorSkill
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = c
	var ground := GwQuakeGround.stamp(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px, 1.0, 2)
	var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
	while run.left > 0.07:  # 들리기 몇 틀 앞에 다 짜여 있다 (30틀 기기에서도)
		run.tick(1.0 / 30.0)
	assert_bool(run._begun).is_false()
	assert_object(run._plan.mesh).is_not_null()
	while run.left > -0.05:
		run.tick(1.0 / 60.0)
	assert_array(ctx.fx.find_children("*", "BrokenGroundFx", true, false)).is_empty()
	var fx := run._wave as GwLiftedGround
	assert_object(fx).is_not_null()
	assert_object((fx.get_child(0) as MeshInstance2D).mesh).is_same(run._plan.mesh)
	assert_int(ctx.fx.find_children("*", "GwLiftedGround", true, false).size()).is_equal(1)
	assert_float(fx.life).is_less(run.time + 0.8)
	var next := GwLiftedGround.raise(ctx, ground, run.time)  # 다시 들면 앞의 것은 비킨다
	assert_bool(fx.is_queued_for_deletion()).is_true()
	run._wave = next
	assert_bool(run.cancel()).is_true()
	assert_bool(next.is_queued_for_deletion()).is_true()
