extends CardsV4Rig
## 정복자가 갈라 놓은 땅의 칸 (GwQuakeCells): 셈으로 되짚은 칸이 바닥에 그려진 금과 같다. 들리는 조각(GwLiftPlan)이 그 금에서 뜯긴다.

const REACH := 330.0
const TIME := 0.7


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
			assert_float(got.distance_to(cells.site(c))).is_less(3.25)


## 조각의 둘레는 바닥에 그려진 금이다: 꼭짓점마다 가장 가까운 칸 셋(적어도 둘)에서 같은 거리고, 매끈한 호가 아니라 꺾인다. 조각끼리 겹치지 않는다.
func test_the_pieces_tear_along_the_drawn_cracks() -> void:
	var sizes := {}  # 꼭짓점 수가 저마다 다르다
	for n in 8:
		var cells := GwQuakeCells.new(n / 8.0)
		var sites := cells.between(0.0, REACH * 1.4)
		var plan := GwLiftPlan.new(REACH, TIME, Rect2(), n / 8.0)
		while plan.look():
			pass
		var plates := plan.pieces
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


## 셰이더의 칸 셈과 같은 셈이다 (하나만 바꾸면 조각이 금에서 어긋난다).
func test_the_shader_draws_the_same_cells() -> void:
	var code := GwQuakeGround.SHADER.code
	for bit: String in ["vec3(0.1031, 0.103, 0.0973)", "a.yzx + 33.33", "seed * vec2(37.7, 17.3)", "0.25 + 0.5 * abs(fract((a.xx + a.yz) * a.zy) * 2.0 - 1.0) + vec2(shift(c.y), 0.0)", "0.5 * mod(row, 2.0)", "seed * 19.0", "cell = 86.0"]:
		assert_bool(code.contains(bit)).override_failure_message(bit).is_true()


## 조각이 들리는 땅(번지는 땅, 완성, 짝패가 부를 땅)만 새 칸을 쓴다: 0장과 깊은 옥새의 땅은 예전 칸 그대로다. 새 칸에는 네모가 없다시피 하다.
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
