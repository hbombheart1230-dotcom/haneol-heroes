extends CardsV4Rig
## 번지는 땅의 그림 (33, RollingGround): 판이 안에서 밖으로 줄지어 일어섰다 넘어간다. 서는 때가 피해와 맞고, 맞는 끝을 넘지 않고, 옥새가 누른 땅은 그대로다.

const REACH := 330.0
const TIME := 0.7


func test_rows_stand_when_the_wave_passes_and_stay_inside() -> void:
	var plates := RollingGround.plan(REACH, TIME)
	assert_int(plates.size()).is_equal(5)
	var last := -1.0
	for row in 2:
		var mine := plates.filter(func(p: BrokenGround.Plate) -> bool: return p.beat == row)
		assert_int(mine.size()).is_equal(RollingGround.TURNS[row].size())
		var first: float = mine.map(func(p: BrokenGround.Plate) -> float: return p.when).min()
		assert_float(first).override_failure_message("줄 %d" % row).is_greater(last)
		last = first
	for p in plates:
		assert_float(p.when).is_between(TIME * p.at.length() / REACH - 0.07, TIME * p.at.length() / REACH)
		assert_bool(Geometry2D.is_point_in_polygon(p.at, p.shape)).is_true()  # 부채로 나눠 그린다
		for v in p.shape:
			assert_float(v.length()).is_less_equal(REACH)


func test_the_sealed_ground_does_not_lift() -> void:
	for side: float in [182.0, 247.0]:  # 옥새의 가장 작은 것과 큰 것: 정해 둔 자리는 옥새를 비켜 있다
		var at := Rect2(-side * 0.5, ConquerorSealFx.ahead_of(side, REACH) - side * 0.5, side, side)
		assert_int(RollingGround.plan(REACH, TIME, at).size()).is_equal(5)
	var seal := Rect2(-100, -300, 200, 200)
	var plates := RollingGround.plan(REACH, TIME, seal)
	assert_int(plates.size()).is_between(1, 4)
	for p in plates:
		for v in p.shape:
			assert_bool(seal.has_point(v)).is_false()


func test_spread_card_rolls_once_and_goes_away() -> void:
	SkillGrowthData.mode = 0
	for card: StringName in [&"conq_spread", &""]:
		var want := {&"conq_power": 3, &"conq_wide": 3}
		if card != &"":
			want[card] = 1
		var c := _build(GW, want).hero.kit.counter as ConquerorSkill
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		ctx.skill = c
		var end := c.radius + c.ring_edge_px
		var side := ConquerorSealFx.size_at(c.stamp_vfx, c.vfx_level)
		var seal := Rect2(-side * 0.5, ConquerorSealFx.ahead_of(side, end) - side * 0.5, side, side)
		assert_int(RollingGround.plan(end, TIME, seal).size()).override_failure_message("끝 %.0f 옥새 %.0f" % [end, side]).is_equal(5)
		GwQuakeGround.stamp(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px, 1.0, 2)
		var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
		while run.left > -0.05:
			run.tick(1.0 / 60.0)
		var found := ctx.fx.find_children("*", "BrokenGroundFx", true, false)
		assert_int(found.size()).is_equal(1 if card != &"" else 0)  # 완성은 판이 서지 않는다
		if card == &"":
			continue
		var fx := found[0] as BrokenGroundFx
		assert_float(fx.life).is_less(1.4)
		RollingGround.clear(Vector2(500, 0))
		assert_bool(fx.is_queued_for_deletion()).is_false()  # 다른 자리의 짝패는 상관없다
		assert_bool(run.cancel()).is_true()
		assert_bool(fx.is_queued_for_deletion()).is_true()  # 구역을 넘으면 함께 걷힌다


## 그 땅을 짝패가 새로 들어 올리면 서 있던 판은 비킨다.
func test_the_pair_takes_the_ground_over() -> void:
	ctx = SkillContext.new()
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var ground := GwQuakeGround.stamp(ctx.fx, Vector2(40, 0), REACH, 1.0, 2)
	var fx := RollingGround.roll(ctx, ground, TIME)
	assert_object(fx).is_not_null()
	RollingGround.clear(Vector2(40, 0))
	assert_bool(fx.is_queued_for_deletion()).is_true()
