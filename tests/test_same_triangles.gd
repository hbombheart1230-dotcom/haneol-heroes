extends GdUnitTestSuite
## 틀마다 점을 새로 셈하던 효과를 가볍게 고친 뒤에도 (12-23 '유성과 같은 병') 그려지는 세모가 예전 셈과 같은지.
## 예전 셈은 아래에 그대로 옮겨 두었다 (_old_*).

const NEAR := Vector2(0.02, 0.02)


## 광개토 낙뢰 줄기: 그어지는 중·다 그은 뒤·마르는 중, 네 겹 굵기에서 점·그림 좌표가 같다.
func test_gw_bolt_spine_matches_old_strips() -> void:
	var layer: GwBoltLayer = auto_free(GwBoltLayer.new())
	VfxRng.seed_for_test(5)
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(Vector2(20.0 * (i % 2), -420.0 + 60.0 * i))
	layer.add(pts, 28.0, Color(1, 0.93, 0.3, 1), 1.0, Color(0, 0, 0, 0.8), 1.35, 0.24, 0.22, 1.35)
	VfxRng.reset()
	assert_int(layer.count()).is_greater(1)
	for it in layer._items:
		for cut: Vector2 in [Vector2(0, 0.31), Vector2(0, 1), Vector2(0.22, 1), Vector2(0.06, 0.94), Vector2(0.4, 0.4)]:
			for streak in [false, true]:
				var p := PackedVector2Array()
				var c := PackedColorArray()
				var u := PackedVector2Array()
				_old_bolt_strip(p, c, u, it, cut.x, cut.y, 17.0, Color.RED, streak)
				var b := GwBoltLayer.Buf.new()
				if layer._spine(it, cut.x, cut.y):
					layer._emit(b, 17.0, Color.RED, streak)
				assert_int(b.idx.size()).is_equal(p.size())
				var off := 0
				for k in b.idx.size():
					var v := b.idx[k]
					off += int(not b.pts[v].is_equal_approx(p[k]) and b.pts[v].distance_to(p[k]) > 0.02)
					off += int(b.uvs[v].distance_to(u[k]) > 0.001) + int(b.cols[v] != c[k])
				assert_int(off).override_failure_message("%s %s" % [cut, streak]).is_equal(0)


## 사임당 먹 털기 획 (부채꼴·한 줄·고리): 그려지는 중과 다 그린 뒤, 두 겹 굵기.
func test_brush_flick_ribbon_matches_old_quads() -> void:
	var fx: BrushFlickFx = auto_free(BrushFlickFx.new())
	var arcs := {0: 110.0, 1: 5.0, 2: 360.0}
	for shape: int in arcs:
		var i := fx._next
		fx.flick(Vector2(30, 40), Vector2(1, 0.4), 150.0, arcs[shape], 2, Color.WHITE)
		assert_int(fx._shape[i]).is_equal(shape)
		var n := 2 if shape == 1 else 9
		for shown: float in [0.37, 1.0]:
			fx._marks(i, n, shown)
			for wk: float in [1.0, 0.35]:
				fx._bt.clear()
				fx._ribbon(i, wk, Color.RED)
				var want := PackedVector2Array()
				var want_u := PackedVector2Array()
				for j in n:
					var u0 := float(j) / n
					if u0 >= shown:
						break
					var u1 := minf(float(j + 1) / n, shown)
					var q := _old_flick_quad(fx, i, u0, u1, wk)
					var qu := [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)]
					for k in [0, 1, 2, 0, 2, 3]:
						want.append(q[k])
						want_u.append(qu[k])
				assert_int(fx._bt.indices.size()).is_equal(want.size())
				for k in want.size():
					var v := fx._bt.indices[k]
					assert_vector(fx._bt.points[v]).is_equal_approx(want[k], NEAR)
					assert_vector(fx._bt.uvs[v]).is_equal_approx(want_u[k], Vector2(0.001, 0.001))
				fx._bt.clear()


## 대장 원소 붓획: 보통 호·쓸려 가는 호·터져 나가는 호·꼬인 줄에서, 그어지는 중과 꼬리가 뒤쫓는 중.
func test_element_stroke_matches_old_ribbon() -> void:
	for kind: String in ["arc", "travel", "lead", "straight", "twist"]:
		var fx: ElementStrokeFx = auto_free(ElementStrokeFx.new())
		var d := ElementStrokeData.new()
		fx.data = d
		fx.dir = Vector2(0.6, -0.8)
		fx.side = -1.0
		fx.shift = 0.2
		fx.uv = Rect2(0.1, 0.9, 0.7, -0.6)
		match kind:
			"travel":
				d.travel = 0.5
				d.travel_tail = 0.4
				fx._t = 0.1
			"lead":
				fx.lead = 0.7
			"straight":
				d.straighten = 0.4
			"twist":
				fx.line_len = 800.0
				fx.twist_amp = 30.0
		for span: Vector2 in [Vector2(0, 0.4), Vector2(0, 1), Vector2(0.3, 0.9)]:
			fx._build(span.x, span.y)
			var old := _old_element(fx, span.x, span.y)
			assert_array(Array(fx._idx)).is_equal(Array(old[3]))
			assert_int(fx._pts.size()).is_equal(old[0].size())
			assert_array(Array(fx._cols)).is_equal(Array(old[2]))
			var off := 0
			for i in fx._pts.size():
				off += int(fx._pts[i].distance_to(old[0][i]) > 0.02) + int(fx._uvs[i].distance_to(old[1][i]) > 0.001)
			assert_int(off).override_failure_message("%s %s" % [kind, span]).is_equal(0)


static func _old_element(fx: ElementStrokeFx, h0: float, h: float) -> Array:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var sw := fx.width * fx.swell()
	var hero := fx.clear_ref.get_ref() as Node2D if fx.clear_ref else null
	var hero_at := fx.to_local(hero.global_position) if is_instance_valid(hero) else Vector2.INF
	var segs := ElementStrokeFx.SEGS if fx.line_len < 700.0 else ElementStrokeFx.SEGS * 3  # 긴 띠: 마디가 길면 가늘어지는 꼬리가 톱니로 꺾여 보인다
	for i in segs + 1:
		var u := float(i) / segs
		var q := lerpf(h0, h, u)
		var at := fx.point(q)
		var tan := (fx.point(q + 0.01) - fx.point(q - 0.01)).normalized()
		var n := Vector2(-tan.y, tan.x) * fx.side
		var along := q / h if h0 > 0.0 else u  # 꼬리가 지워질 때 그림을 찌그러뜨리지 않게: 앞끝 기준 자리
		var w := sw * fx.profile(along) * fx.clear_mul(at, hero_at) * (smoothstep(0.0, 0.35, u) if h0 > 0.0 else 1.0)
		pts.append(at - n * w * 0.5)
		pts.append(at + n * w * 0.5)
		uvs.append(fx.uv.position + Vector2(along * fx.data.tex_end, 0.0) * fx.uv.size)
		uvs.append(fx.uv.position + Vector2(along * fx.data.tex_end, 1.0) * fx.uv.size)
		cols.append(fx.data.tint)
		cols.append(fx.data.tint)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	return [pts, uvs, cols, idx]


static func _old_bolt_strip(pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array, it: Dictionary,
		s0: float, s1: float, width: float, col: Color, streak: bool) -> void:
	if col.a <= 0.0 or width <= 0.0 or s1 - s0 <= 0.0005:
		return
	var src: PackedVector2Array = it["pts"]
	var lens: PackedFloat32Array = it["len"]
	var total := lens[lens.size() - 1]
	if total <= 0.0:
		return
	# 보이는 마디 점과 그 점의 전체 몫
	var vp := PackedVector2Array()
	var vs := PackedFloat32Array()
	var a := s0 * total
	var b := s1 * total
	vp.append(GwBoltLayer._at(src, lens, a))
	vs.append(s0)
	for i in range(1, src.size() - 1):
		if lens[i] > a and lens[i] < b:
			vp.append(src[i])
			vs.append(lens[i] / total)
	vp.append(GwBoltLayer._at(src, lens, b))
	vs.append(s1)
	var prev_l := Vector2.ZERO
	var prev_r := Vector2.ZERO
	var prev_u := 0.0
	for i in vp.size():
		var dir := (vp[mini(i + 1, vp.size() - 1)] - vp[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-dir.y, dir.x)
		var hw := width * 0.5 * GwBoltLayer.tip(vs[i]) * GwBoltLayer.profile(it, vs[i])
		var l := vp[i] + n * hw
		var r := vp[i] - n * hw
		var u := lerpf(0.12, 0.45, vs[i]) if streak else vs[i]
		if i > 0:
			pts.append_array(PackedVector2Array([prev_l, prev_r, r, prev_l, r, l]))
			uvs.append_array(PackedVector2Array([Vector2(prev_u, 0), Vector2(prev_u, 1), Vector2(u, 1),
				Vector2(prev_u, 0), Vector2(u, 1), Vector2(u, 0)]))
			for k in 6:
				cols.append(col)
		prev_l = l
		prev_r = r
		prev_u = u


static func _old_flick_quad(fx: BrushFlickFx, i: int, u0: float, u1: float, wk: float) -> PackedVector2Array:
	var _pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var d := fx.data
	var o := fx._origin[i]
	var r := fx._range[i]
	var taper0 := pow(sin(PI * clampf(u0, 0.02, 0.98)), 0.6)
	var taper1 := pow(sin(PI * clampf(u1, 0.02, 0.98)), 0.6)
	match fx._shape[i]:
		1:  # 한 줄 곧은 획
			var dir := Vector2.from_angle(fx._angle[i])
			var side := dir.orthogonal()
			var a := o + dir * r * lerpf(d.streak_from, 1.0, u0)
			var b := o + dir * r * lerpf(d.streak_from, 1.0, u1)
			var h0 := d.streak_width * 0.5 * wk * taper0
			var h1 := d.streak_width * 0.5 * wk * taper1
			_pts[0] = a - side * h0
			_pts[1] = b - side * h1
			_pts[2] = b + side * h1
			_pts[3] = a + side * h0
		_:  # 부채꼴·고리: 판정 각도를 따라 휘어진 획
			var ring := fx._shape[i] == 2
			var mid := r * (d.ring_mid if ring else d.arc_mid)
			var w := (d.ring_width if ring else d.arc_width) * 0.5 * wk
			if ring:
				taper0 = 0.6 + 0.4 * taper0
				taper1 = 0.6 + 0.4 * taper1
			var start := fx._angle[i] - fx._arc[i] * 0.5 if not ring else fx._angle[i]
			var a0 := start + fx._arc[i] * u0
			var a1 := start + fx._arc[i] * u1
			var v0 := Vector2.from_angle(a0)
			var v1 := Vector2.from_angle(a1)
			_pts[0] = o + v0 * (mid - w * taper0)
			_pts[1] = o + v1 * (mid - w * taper1)
			_pts[2] = o + v1 * (mid + w * taper1)
			_pts[3] = o + v0 * (mid + w * taper0)
	return _pts
