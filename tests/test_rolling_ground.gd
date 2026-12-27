extends CardsV4Rig
## 번지는 땅의 그림 (33, RollingGround): 판이 안에서 밖으로 줄지어 일어섰다 넘어간다. 서는 때가 피해와 맞고, 맞는 끝을 넘지 않고, 옥새가 누른 땅은 그대로다.

const REACH := 330.0
const TIME := 0.7


func test_rows_stand_when_the_wave_passes_and_stay_inside() -> void:
	for n in 12:
		_check(RollingGround.plan(REACH, TIME, Rect2(), n / 12.0))


func _check(plates: Array[BrokenGround.Plate]) -> void:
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
		for n in 12:
			assert_int(RollingGround.plan(REACH, TIME, at, n / 12.0).size()).is_equal(5)
	var seal := Rect2(-100, -300, 200, 200)
	var plates := RollingGround.plan(REACH, TIME, seal)
	assert_int(plates.size()).is_between(1, 5)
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


## 판의 둘레는 바닥에 그려진 금이다: 꼭짓점마다 가장 가까운 칸 셋(적어도 둘)에서 같은 거리고, 매끈한 호가 아니라 꺾인다. 판끼리 겹치지 않는다.
func test_the_plates_tear_along_the_drawn_cracks() -> void:
	for n in 8:
		var cells := GwQuakeCells.new(n / 8.0)
		var sites := cells.between(0.0, REACH * 1.4)
		var plates := RollingGround.plan(REACH, TIME, Rect2(), n / 8.0)
		for p in plates:
			assert_int(p.shape.size()).is_greater(3)
			for v in p.shape:
				var far := sites.map(func(c: Vector2i) -> float: return cells.site(c).distance_to(v))
				far.sort()
				assert_float(far[1] - far[0]).is_less(2.6)
			for i in p.shape.size():  # 축에서 모든 변이 보인다 (부채로 나눠 그려도 접히지 않는다)
				var b := p.shape[(i + 1) % p.shape.size()]
				if p.shape[i].distance_to(b) >= 3.0:
					assert_float((p.shape[i] - p.at).cross(b - p.at)).is_greater(0.0)
			for o in plates:
				assert_bool(o != p and Geometry2D.is_point_in_polygon(o.at, p.shape)).is_false()
		var sizes := {}
		for p in plates:
			sizes[p.shape.size()] = true
		assert_int(sizes.size()).is_greater(1)


## 셰이더의 칸 셈과 같은 셈이다 (하나만 바꾸면 판이 금에서 어긋난다).
func test_the_shader_draws_the_same_cells() -> void:
	var code := GwQuakeGround.SHADER.code
	for bit: String in ["vec3(0.1031, 0.103, 0.0973)", "a.yzx + 33.33", "seed * vec2(37.7, 17.3)", "0.12 + 0.76 * fract((a.xx + a.yz) * a.zy)", "seed * 19.0", "cell = 86.0"]:
		assert_bool(code.contains(bit)).override_failure_message(bit).is_true()


## 판마다 흙덩이 몇이 같은 그물에 실린다. 짝패의 판에는 없다.
func test_crumbs_ride_in_the_same_mesh() -> void:
	var crumbs := func(plates: Array[BrokenGround.Plate]) -> int:
		var cols: PackedColorArray = BrokenGroundFx.mesh(plates).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		return Array(cols).filter(func(c: Color) -> bool: return c.b < 0.2).size()
	assert_int(crumbs.call(RollingGround.plan(REACH, TIME))).is_greater(12)
	assert_int(crumbs.call(BrokenGround.plan(REACH, Vector2.ZERO))).is_equal(0)
