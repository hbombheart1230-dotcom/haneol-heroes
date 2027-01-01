extends GdUnitTestSuite
## 순신 초승달 획의 그물 (YiBowStroke.crescent_mesh): 줄·마디마다 같은 셈을 한 번만 하게 고친 뒤에도
## 정점마다 따로 셈하던 옛 식(아래 _old)과 자리·그림 자리·색이 모두 똑같다 (비슷함이 아니라 같음).


## 모양·때를 바꿔 가며: 결 끊김 있음·없음, 마르는 중, 날아가는 중, 긴 칼바람(뾰족 끝·떠난 쪽 붓끝), 그만둔 획.
func _cases() -> Array[YiBowStroke]:
	var out: Array[YiBowStroke] = []
	for dry: float in [0.0, 0.25, 0.6]:
		for shape in 3:
			for turn in 3:
				var n: YiBowStroke = auto_free(YiBowStroke.new())
				n.sw = SwingStripData.new()
				n.dir = Vector2.from_angle(0.7 + 1.9 * turn)
				n.side = -1.0 if turn == 1 else 1.0
				n._seed = 17 + turn * 31
				n.cres_th = 72.0 + 20.0 * shape
				n.cres_dry = dry
				n.cres_strands = 6 + shape * 3
				n.cres_seed = 3 + turn
				n.cres_mul = [1.0, 0.78, 0.56][turn]
				n.cres_shade = Color(0.1, 0.12, 0.2, 0.8)
				n.arc_half = 0.6
				n.arc_r = 420.0
				if shape >= 1:
					n.fly_r0 = 90.0
					n.fly_t0 = 0.02
					n.fly_t = 0.26
					n.cres_thin = 0.4
				if shape == 2:
					n.cres_tip = 0.3
					n.cres_root = 0.55
					n.cres_grow = Vector2(0.4, 0.7)
				out.append(n)
	return out


func test_mesh_is_bit_for_bit_the_old_one() -> void:
	var seen := 0
	for n in _cases():
		for t: float in [0.01, 0.05, 0.1, 0.17, 0.25, 0.4, 0.55]:
			n._t = t
			var k := n.sw.shown(t)
			if k <= 0.001:
				continue
			for shade: bool in [false, true]:
				var now := n.crescent_mesh(k, shade)
				var was := _old(n, k, shade)
				for i in 3:
					assert_bool(now[i] == was[i]).override_failure_message("다름: 표 %d, t %.2f, 그림자 %s, 마름 %.2f, 가닥 %d" % [i, t, shade, n.cres_dry, n.cres_strands]).is_true()
				seen += 1
	assert_int(seen).is_greater(200)


## 가닥 수·씨앗은 획을 만든 뒤에 정해진다 (YiStormStrokes): 잡음 격자가 옛 값에 남지 않는다.
func test_lattice_follows_late_changes() -> void:
	var n := _cases()[10]
	n._t = 0.1
	n.crescent_mesh(1.0, false)
	n.cres_strands += 4
	n.cres_seed += 9
	assert_bool(n.crescent_mesh(1.0, false)[2] == _old(n, 1.0, false)[2]).is_true()


## 값만 적는다 (시각은 기계 따라 흔들려 시험으로 삼지 않는다).
func test_cost_line() -> void:
	var n := _cases()[13]
	n._t = 0.1
	var us := [0, 0]
	for round in 3:
		var t0 := Time.get_ticks_usec()
		for i in 60:
			_old(n, 1.0, false)
		var t1 := Time.get_ticks_usec()
		for i in 60:
			n.crescent_mesh(1.0, false)
		us[0] += t1 - t0
		us[1] += Time.get_ticks_usec() - t1
	print("[crescent-mesh] old %.0f us, new %.0f us per layer (PC, 디버그 판)" % [us[0] / 180.0, us[1] / 180.0])


## 고치기 전 식 그대로 (53e91699의 _draw_crescent).
static func _old(n: YiBowStroke, k: float, shade: bool) -> Array:
	var br := n.sw.ink(n._t) * n.sw.bright_k
	var e := pow(clampf((n._t - n.fly_t0) / n.fly_t, 0.0, 1.0), 1.6) if n.fly_t > 0.0 else 1.0
	var sc := lerpf(n.cres_chord0_k, 1.0, e)
	var chord := n.cres_chord * sc
	var rc := maxf(chord * n.cres_ratio, chord * 0.5 / n.cres_sin)
	var phi := asin(minf(chord * 0.5 / rc, n.cres_sin))
	var c0 := n.dir * (n._arc_now() - rc)
	var ortho := n.dir.orthogonal()
	var dry_k := clampf((n._t - n.sw.draw - n.sw.hold) / maxf(n.sw.dry, 0.001), 0.0, 1.0)
	var tk := lerpf(n.cres_grow.x, 1.0, minf(e / n.cres_grow.y, 1.0)) if n.cres_grow.y > 0.0 else (lerpf(1.0, n.cres_thin, e) if n.cres_thin > 0.0 else sc)
	var th := minf(n.cres_th * tk * n.sw.volume(n._t), rc * 0.8)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var dim := n.cres_shade.a * YiBowStroke.SHADE_K * (1.0 - clampf(n._t / n.sw.life(), 0.0, 1.0))
	var w := th * (n.cres_shade_k if shade else 1.0)
	var top := rc + (w - th) * 0.5
	for i in YiBowStroke.SEGS + 1:
		var u := float(i) / YiBowStroke.SEGS
		var p := u * k
		var ang := (p * 2.0 - 1.0) * phi * n.side
		var radial := n.dir * cos(ang) - ortho * sin(ang)
		var tw := w * n.taper(u, k)
		for j in YiBowStroke.ROWS:
			var v := float(j) / (YiBowStroke.ROWS - 1)
			var thr := 0.08 + 0.92 * (u * 0.8 + fposmod(sin(float(n._seed + j * 7) * 12.9898) * 43758.5453, 1.0) * 0.2)
			var a := 1.0 if dry_k <= 0.0 else clampf((thr - dry_k) / 0.25, 0.0, 1.0)
			var need := n.cres_dry * (0.25 + 0.75 * v)
			a *= n.cres_mul * (1.0 if need <= 0.0 else clampf((_vn(v, p, n.cres_strands, 5, n.cres_seed) - need + 0.18) / 0.18, 0.0, 1.0))
			pts.append(c0 + radial * (top - w * 0.5 + tw * (0.5 - v)))
			uvs.append(Vector2(1.0 - k + p, v))
			cols.append(Color(n.cres_shade, dim * a) if shade else Color(br, br, br, a))
	return [pts, uvs, cols]


static func _vn(v: float, p: float, nv: int, np_: int, seed: int) -> float:
	var a := clampf(v, 0.0, 1.0) * nv
	var b := clampf(p, 0.0, 1.0) * np_
	var i := int(a)
	var j := int(b)
	var f := a - i
	var g := b - j
	f = f * f * (3.0 - 2.0 * f)
	g = g * g * (3.0 - 2.0 * g)
	return lerpf(lerpf(YiBowStroke._h(i, j, seed), YiBowStroke._h(i + 1, j, seed), f), lerpf(YiBowStroke._h(i, j + 1, seed), YiBowStroke._h(i + 1, j + 1, seed), f), g)
