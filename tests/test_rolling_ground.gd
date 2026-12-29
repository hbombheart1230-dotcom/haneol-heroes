extends CardsV4Rig
## 이어 솟는 땅의 그림: 완성은 판이 안에서 밖으로 낮게 (33, RollingGround), 번지는 땅은 금에서 터지는 획 (37, GwGroundBurst.rolling). 때가 피해와 맞고, 맞는 끝을 넘지 않고, 옥새가 누른 땅은 그대로다.

const REACH := 330.0
const TIME := 0.7
const MANY := Vector2i(6, 34)  ## 물결 하나에 서는 판의 수 (낮은 판은 칸마다 하나)


func test_rows_stand_when_the_wave_passes_and_stay_inside() -> void:
	for n in 12:
		_check(RollingGround.plan(REACH, TIME, Rect2(), n / 12.0))


func _check(plates: Array[BrokenGround.Plate]) -> void:
	assert_int(plates.size()).is_between(MANY.x, MANY.y)
	var tall := [0.0, 0.0]  # 줄마다 고른 높이: 바깥 줄이 안쪽 줄보다 높다
	for row in 2:
		var mine := plates.filter(func(p: BrokenGround.Plate) -> bool: return p.beat == row)
		assert_int(mine.size()).is_greater(1)
		for p: BrokenGround.Plate in mine:
			tall[row] += p.high / mine.size()
	assert_float(tall[1]).is_greater(tall[0] * 1.3)
	var turn := plates.duplicate()  # 안에서 밖으로
	turn.sort_custom(func(x: BrokenGround.Plate, y: BrokenGround.Plate) -> bool: return x.at.length() < y.at.length())
	assert_float(turn[-1].when - turn[0].when).is_greater(0.1)
	for p in plates:
		assert_float(TIME * p.at.length() / REACH).is_between(p.when, p.when + RollingGround.HOLD)  # 피해가 지날 때 서 있다
		assert_bool(Geometry2D.is_point_in_polygon(p.at, p.shape)).is_true()  # 부채로 나눠 그린다
		for v in p.shape:
			assert_float(v.length()).is_less_equal(REACH)


func test_the_sealed_ground_does_not_lift() -> void:
	for side: float in [182.0, 320.0]:  # 가운데에 찍힌 옥새의 둘레에 판이 줄지어 선다
		var at := Rect2(-side * 0.5, -side * 0.5, side, side)
		for n in 12:
			assert_int(RollingGround.plan(REACH, TIME, at, n / 12.0).size()).is_between(MANY.x, MANY.y)
	var seal := Rect2(-160, -160, 320, 320)
	for n in 12:
		for p in RollingGround.plan(REACH, TIME, seal, n / 12.0):
			assert_bool(seal.has_point(p.at)).is_false()
			for v in p.shape:
				assert_bool(seal.grow(-36.0).has_point(v)).is_false()  # 가장자리에 모서리만 걸친 칸까지 (넓이는 NICK 안)


func test_both_forms_roll_once_and_go_away() -> void:
	SkillGrowthData.mode = 0
	for card: StringName in [&"conq_spread", &"major_restamp"]:
		var want := {&"conq_power": 3, &"conq_wide": 3}
		want[card] = 1
		var c := _build(GW, want).hero.kit.counter as ConquerorSkill
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		ctx.skill = c
		var end := c.radius + c.ring_edge_px
		var side := ConquerorSealFx.size_at(c.stamp_vfx, c.vfx_level)
		var seal := Rect2(-side * 0.5, -side * 0.5, side, side)
		assert_int(RollingGround.plan(end, TIME, seal).size()).override_failure_message("끝 %.0f 옥새 %.0f" % [end, side]).is_between(MANY.x, MANY.y)
		GwQuakeGround.stamp(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px, 1.0, 2)
		var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
		if card == &"conq_spread":  # 번지는 땅: 판을 들지도 셈하지도 않는다. 획만
			while run.left > -0.05:
				run.tick(1.0 / 60.0)
			assert_object(run._plan).is_null()
			assert_array(ctx.fx.find_children("*", "BrokenGroundFx", true, false)).is_empty()
			var burst := run._wave as GwGroundBurst
			assert_object(burst).is_not_null()
			assert_float(burst.life).is_between(run.time, run.time + 0.7)
			assert_bool(run.cancel()).is_true()
			assert_bool(burst.is_queued_for_deletion()).is_true()
			continue
		for i in 8:  # 쾅과 솟음 사이에 틀마다 조금씩 미리 셈해 둔다
			run.tick(1.0 / 60.0)
		assert_float(run.left).is_greater(0.0)
		assert_int(run._plan.plates.size() if run._plan else 0).is_greater(0)
		while run.left > 0.07:  # 솟기 몇 틀 앞에 칸도 그물도 다 되어 있다
			run.tick(1.0 / 30.0)
		assert_bool(run._begun).is_false()
		assert_array(run._plan._todo).is_empty()
		assert_object(run._plan._mesh).is_not_null()
		while run.left > -0.05:
			run.tick(1.0 / 60.0)
		assert_object(run._wave.plates[0]).is_same(run._plan.plates[0])
		assert_object((run._wave.get_child(0) as MeshInstance2D).mesh).is_same(run._plan._mesh)
		var found := ctx.fx.find_children("*", "BrokenGroundFx", true, false)
		assert_int(found.size()).is_equal(1)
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
	var pair := GwGroundBurst.along(ctx.fx, ground, Vector2(40, 0), BrokenGround.plan(REACH, Vector2.ZERO))  # 짝패가 먼저 들었으면 물결의 판은 안 선다
	assert_object(RollingGround.roll(ctx, ground, TIME)).is_null()
	pair.queue_free()
	assert_object(RollingGround.roll(ctx, ground, TIME)).is_not_null()


## 기다리는 동안 틀마다 하나씩 셈해도 한꺼번에 셈한 것과 같다 (판이 서는 틀에 셈이 몰리지 않는다).
func test_the_plates_are_worked_out_ahead() -> void:
	var r := RollingGround._start(REACH, TIME, Rect2(), 0.3)
	var steps := 0
	while r.step():
		steps += 1
		assert_int(r.plates.size()).is_less_equal(steps)
	assert_int(steps).is_greater(8)
	var whole := RollingGround.plan(REACH, TIME, Rect2(), 0.3)
	assert_array(r.plates.map(func(p: BrokenGround.Plate) -> Vector2: return p.at)).is_equal(whole.map(func(p: BrokenGround.Plate) -> Vector2: return p.at))


## 셰이더(32비트 셈)와 되짚은 칸이 가장자리 이빨의 절반 안에서 같다 (잰 값은 2px 안, 접기 전에는 60px까지 튀었다). 끝자리 하나로 칸이 건너편으로 튀지 않는다.
func test_the_cells_agree_in_shader_precision() -> void:
	var f := PackedFloat32Array([0.0])
	var r32 := func(v: float) -> float:
		f[0] = v
		return f[0]
	for n in 60:
		var mark: float = r32.call(n / 60.0 + 0.003)
		var cells := GwQuakeCells.new(mark)
		for c in cells.between(0.0, REACH):
			var px: float = r32.call(c.x + r32.call(mark * r32.call(37.7)))
			var py: float = r32.call(c.y + r32.call(mark * r32.call(17.3)))
			var a := [r32.call(px * r32.call(0.1031)), r32.call(py * r32.call(0.103)), r32.call(px * r32.call(0.0973))]
			a = a.map(func(v: float) -> float: return r32.call(v - floorf(v)))
			var d := 0.0
			for i in 3:
				d = r32.call(d + r32.call(a[i] * r32.call(a[[1, 2, 0][i]] + r32.call(33.33))))
			a = a.map(func(v: float) -> float: return r32.call(v + d))
			var got := Vector2.ZERO
			for i in 2:
				var v: float = r32.call(r32.call(a[0] + a[1 + i]) * a[2 - i])
				got[i] = 0.25 + 0.5 * absf(r32.call(r32.call(v - floorf(v)) * 2.0) - 1.0) + (0.5 * posmod(c.y, 2) if i == 0 else 0.0)
			got = (Vector2(c) + got - Vector2.ONE * mark * 19.0) * GwQuakeCells.CELL
			assert_float(got.distance_to(cells.site(c))).is_less(BrokenGroundFx.JAG * 0.5)


## 판의 둘레는 바닥에 그려진 금이다: 꼭짓점마다 가장 가까운 칸 셋(적어도 둘)에서 같은 거리고, 매끈한 호가 아니라 꺾인다. 판끼리 겹치지 않는다.
func test_the_plates_tear_along_the_drawn_cracks() -> void:
	var sizes := {}  # 꼭짓점 수가 저마다 다르다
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
		for p in plates:
			sizes[p.shape.size()] = true
	assert_int(sizes.size()).is_greater(1)


## 셰이더의 칸 셈과 같은 셈이다 (하나만 바꾸면 판이 금에서 어긋난다).
func test_the_shader_draws_the_same_cells() -> void:
	var code := GwQuakeGround.SHADER.code
	for bit: String in ["vec3(0.1031, 0.103, 0.0973)", "a.yzx + 33.33", "seed * vec2(37.7, 17.3)", "0.25 + 0.5 * abs(fract((a.xx + a.yz) * a.zy) * 2.0 - 1.0) + vec2(shift(c.y), 0.0)", "0.5 * mod(row, 2.0)", "seed * 19.0", "cell = 86.0"]:
		assert_bool(code.contains(bit)).override_failure_message(bit).is_true()


## 판마다 흙덩이 몇이 같은 그물에 실린다. 짝패의 판에는 없다.
func test_crumbs_ride_in_the_same_mesh() -> void:
	var crumbs := func(plates: Array[BrokenGround.Plate]) -> int:
		var cols: PackedColorArray = BrokenGroundFx.mesh(plates).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		return Array(cols).filter(func(c: Color) -> bool: return c.b < 0.2).size()
	assert_int(crumbs.call(RollingGround.plan(REACH, TIME))).is_greater(12)
	assert_int(crumbs.call(BrokenGround.plan(REACH, Vector2.ZERO))).is_equal(0)


## 이어 솟는 땅(번지는 땅, 완성)만 새 칸을 쓴다: 0장과 깊은 옥새의 땅은 예전 칸 그대로다. 새 칸에는 네모가 없다시피 하다.
func test_only_the_rolling_grounds_use_the_loose_cells() -> void:
	SkillGrowthData.mode = 0
	var full := {&"conq_power": 3, &"conq_wide": 3}
	for row: Array in [[{}, 0.0], [full, 0.0], [full.merged({&"major_restamp": 1}), 1.0], [full.merged({&"conq_seal": 1}), 0.0], [full.merged({&"conq_spread": 1}), 1.0]]:
		var c := _build(GW, row[0]).hero.kit.counter as ConquerorSkill
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		ctx.skill = c
		c._ground(ctx, Vector2.ZERO, 0.0)
		var g := GwQuakeGround.find(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px)
		assert_float((g.material as ShaderMaterial).get_shader_parameter("loose")).override_failure_message(str(row[0])).is_equal(row[1])
	var square := 0
	var all := 0
	for n in 12:
		var cells := GwQuakeCells.new(n / 12.0)
		for c in cells.between(0.0, REACH):
			var poly := cells.cell(c)
			var sides := 0
			for i in poly.size():
				if (poly[i][0] as Vector2).distance_to(poly[(i + 1) % poly.size()][0]) > 10.0:
					sides += 1
			all += 1
			square += 1 if sides < 5 else 0
	assert_float(float(square) / all).is_less(0.03)


## 완성의 옆면은 밑으로 갈수록 안으로 파인다: 양 끝이 곧은 세로줄로 서지 않는다.
func test_the_walls_are_eaten_away_below() -> void:
	var plates := RollingGround.plan(REACH, TIME, Rect2(), 0.3)
	var all := [0.0, 0.0]
	for p in plates:
		var one: Array[BrokenGround.Plate] = [p]
		var wide := _widths(BrokenGroundFx.mesh(one), p.at.x)
		for k in 2:
			all[k] += wide[k]
	assert_float(all[1]).is_between(all[0] * 0.5, all[0] * 0.9)


func _widths(mesh: ArrayMesh, x: float) -> Array:
	var arr := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var more: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var wide := [0.0, 0.0]  # 윗변, 밑변에서 축까지 가장 먼 가로 거리
	for i in pts.size():
		if absf(cols[i].b - 0.5) < 0.1 and (more[i * 2] < 0.01 or more[i * 2] > 0.99):
			var k := 1 if more[i * 2] > 0.5 else 0
			wide[k] = maxf(wide[k], absf(pts[i].x - x))
	return wide


## 완성의 판은 낮고, 셰이더가 아는 무너지는 때는 판을 걷는 셈과 같다.
func test_the_full_seal_lifts_lower() -> void:
	var high: float = RollingGround.plan(REACH, TIME, Rect2(), 0.3).map(func(p: BrokenGround.Plate) -> float: return p.high).max()
	assert_float(high).is_between(20.0, 95.0)
	assert_bool((load("res://shaders/gw_broken_ground.gdshader") as Shader).code.contains("TOPPLE = %.2f" % RollingGround.TOPPLE)).is_true()


## 번지는 땅의 획 (37): 셀 수 있을 만큼 두 줄, 안에서 밖으로. 피해가 지나기 바로 앞에 나오고, 뿌리는 맞는 끝 안이고 옥새 밖이다. 바깥 줄이 높다.
func test_the_spread_bursts_in_two_rows_with_the_damage() -> void:
	for side: float in [0.0, 182.0, 320.0]:
		var seal := Rect2(-side * 0.5, -side * 0.5, side, side)
		for n in 20:
			var got := GwGroundBurst.row_strokes(REACH, TIME, seal, n)
			assert_int(got.size()).is_equal(11)
			for s in got:
				var far := s.root.length()
				assert_float(far).is_less(REACH * 0.95)
				assert_bool(seal.grow(30.0).has_point(s.root)).is_false()
				var tip := s.root.x + signf(s.tilt) * s.high * (sin(absf(s.tilt)) + s.bend)  # 눕는 끝까지 맞는 땅 안
				assert_float(Vector2(tip, s.root.y).length()).is_less_equal(REACH + 1.0)
				assert_float(s.when + GwGroundBurst.LEAD).is_equal_approx(TIME * far / REACH, 0.001)
				assert_float(s.when).is_less(GwGroundBurst.LATE)
				assert_float(s.high).is_less(GwGroundBurst.HIGH)
			got.sort_custom(func(a: GwGroundBurst.Stroke, b: GwGroundBurst.Stroke) -> bool: return a.when < b.when)
			assert_float(got[-1].when - got[0].when).is_greater(0.1)
			var mean := func(some: Array) -> float: return some.reduce(func(sum: float, s: GwGroundBurst.Stroke) -> float: return sum + s.high, 0.0) / some.size()
			assert_float(mean.call(got.slice(4))).is_greater(mean.call(got.slice(0, 4)) * 1.1)
	assert_str(GwGroundBurst.SHADER.code).contains("LATE = %.1f;" % GwGroundBurst.LATE)
