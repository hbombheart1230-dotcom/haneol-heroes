extends GdUnitTestSuite
## 칼바람 줄 놓기 (37): 넓게 장은 두 줄 이상이 막타 직전까지 남고, 그림은 화면 끝 안에, 맞는 거리는 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const HOLD := 0.2


func _storm(radius: float, cone: float) -> BladeStormSkill:
	var s := (YI.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	s.radius = radius
	s.cone_deg = cone
	return s


## 0.45초부터 막타 0.1초 전까지 또렷한 줄이 늘 둘 이상 (3·4장).
func test_two_rows_stay_clear_until_the_finale() -> void:
	for wide: Vector2 in [Vector2(700, 80), Vector2(800, 78)]:
		var s := _storm(wide.x, wide.y)
		var l := s.look.crescent
		var total := YiFinalWave.hit_total(s, s.cut_total(1.0))
		var r := YiCrescentFx.swings(s, total)
		for i in 40:
			var t := lerpf(0.45, total - l.stay_end - 0.01, i / 39.0)
			var clear := 0
			for j in r:
				var at := YiCrescentFx.row_time(l, j, r, total, s)
				if at <= t and t <= at + YiStormRows.stay(s, l, j, r, at, total, HOLD) + 0.001:
					clear += 1
			assert_int(clear).override_failure_message("%s %.2f초 %d줄" % [wide, t, clear]).is_between(2, 3)


## 패 없는 칼바람은 머무는 초도 자리도 그대로.
func test_no_card_rows_are_untouched() -> void:
	var s := _storm(400.0, 100.0)
	var l := s.look.crescent
	for j in 4:
		assert_float(YiStormRows.stay(s, l, j, 4, 0.1, 1.0, HOLD)).is_equal(HOLD)
		var g := YiCrescentFx._row(s, l, Vector2.ZERO, Vector2.UP, j, 4)
		var p := YiStormRows.on_screen(s, l, Vector2.ZERO, Vector2.UP, j, 4, 540.0)
		assert_vector(p[0]).is_equal(g[0])
		assert_vector(p[1]).is_equal(g[1])


## 보통 폰(위 480)·폴드 안쪽(위 320) 모두 앞날이 화면 안이고, 줄은 차례로 앞으로 간다.
func test_rows_stop_inside_the_screen() -> void:
	for seen: float in [320.0, 480.0, 540.0]:
		var s := _storm(800.0, 78.0)
		var l := s.look.crescent
		var was := 0.0
		for j in 4:
			var p := YiStormRows.on_screen(s, l, Vector2.ZERO, Vector2.UP, j, 4, seen)
			var chord := (p[0] as Vector2).distance_to(p[1])
			var rc := YiStormStrokes.crescent_rc(0.0, chord)
			var front := -((p[0] as Vector2) + (p[1] as Vector2)).y * 0.5 + rc - sqrt(rc * rc - chord * chord * 0.25)
			assert_float(front).override_failure_message("화면 %d 줄 %d 앞날 %.0f" % [seen, j, front]).is_less(seen)
			assert_float(front).is_greater(was + 15.0)
			was = front


## 긴 칼바람: 줄은 가는 폭보다 훨씬 길게 앞으로, 갈수록 짧아지지 않고 화면 끝 안.
func test_long_strokes_run_forward() -> void:
	var s := _storm(940.0, 29.64)
	s.line_k = 1
	var l := s.look.crescent
	var was := 0.0
	for j in 10:
		var p := YiStormRows.long_at(s, l, Vector2.ZERO, Vector2.UP, j, 10, YiCrescentFx.row_time(l, j, 10, 1.8, s), 1.8, 540.0, l.long_px)
		var far := (p[1] as Vector2).length()
		assert_float((p[0] as Vector2).distance_to(p[1])).is_greater(float(p[3]) * 3.0)
		assert_float(far).is_less(540.0)
		assert_float(far).is_greater_equal(was - 0.5)
		was = far
	assert_float(was).is_greater(480.0)


## 넷째 장은 셋째 장보다 양 끝이 눈에 띄게 길고 (마지막 줄 10% 넘게), 앞날은 화면 안, 끝은 맞는 부채 안.
func test_fourth_card_rows_are_longer() -> void:
	for wide: float in [660.0, 1056.0]:
		var three := _storm(700.0, 80.0)
		var four := _storm(800.0, 78.0)
		var a := YiStormRows.on_screen(three, three.look.crescent, Vector2.ZERO, Vector2.UP, 3, 4, 540.0, wide)
		var b := YiStormRows.on_screen(four, four.look.crescent, Vector2.ZERO, Vector2.UP, 3, 4, 540.0, wide)
		var was := (a[0] as Vector2).distance_to(a[1])
		var now := (b[0] as Vector2).distance_to(b[1])
		assert_float(now).override_failure_message("%.0f → %.0f" % [was, now]).is_greater(was * 1.1)
		assert_float(now).is_less(wide)
		assert_float(-((b[0] as Vector2) + (b[1] as Vector2)).y * 0.5 + YiStormRows.SAG * now).is_less(540.0)


## 번지는 바람 (38, 앞쪽 반원): 앞의 네 줄은 양 끝이 순신과 같은 높이에서 130 → 340px로 퍼지는 거의 온전한 반원, 어느 줄도 등 뒤로 안 가고 앞날은 차례로 나간다.
func test_spread_rows_are_a_front_half_circle() -> void:
	var s := _storm(800.0, 179.0)
	s.side_cuts = 8
	var l := s.look.crescent
	for view: Vector2 in [Vector2(540, 720), Vector2(336, 1680)]:
		var was := 0.0
		for j in 10:
			var p := YiStormRows.on_screen(s, l, Vector2.ZERO, Vector2.UP, j, 10, view.x, view.y)
			var chord := (p[0] as Vector2).distance_to(p[1])
			var ends := -((p[0] as Vector2) + (p[1] as Vector2)).y * 0.5  # 양 끝의 높이 (0 = 순신 바로 옆)
			var front := ends + float(p[2]) * chord
			assert_float(front).override_failure_message("줄 %d 앞날 %.0f" % [j, front]).is_greater(was + (25.0 if j < 4 or view.x > 400.0 else 3.0))
			assert_float(front).is_less(view.x)  # 앞날은 화면 안
			was = front
			assert_float(ends).is_between(-1.0, view.x - 40.0)  # 양 끝은 등 뒤로 안 가고 화면 안에 보인다
			assert_float(chord).is_less_equal(minf(l.row_most, view.y * 0.98) + 0.5)
			if j < 4:
				assert_float(ends).is_equal_approx(0.0, 1.0)
				assert_float(chord * 0.5).is_equal_approx([130.0, 200.0, 270.0, 340.0][j], 1.0)
				assert_float(front / (chord * 0.5)).is_greater(0.85)  # 거의 온전한 반원
	for r in [2, 3, 5]:  # 줄이 적어도 마지막 줄은 맞는 끝까지
		var last := YiCrescentFx._row(s, l, Vector2.ZERO, Vector2.UP, r - 1, r)
		var c := (last[0] as Vector2).distance_to(last[1])
		assert_float(-((last[0] as Vector2) + (last[1] as Vector2)).y * 0.5 + float(last[4]) * c).is_greater(700.0)


## 번지는 바람이 맞는 자리: 정면은 닿는 끝까지, 바로 옆은 맞고 등 뒤는 안 맞는다.
func test_spread_hits_the_front_half_only() -> void:
	var s := _storm(800.0, 179.0)
	s.side_cuts = 8
	assert_bool(s.in_cone(Vector2.ZERO, Vector2.UP, Vector2(200, 0))).is_true()
	assert_bool(s.in_cone(Vector2.ZERO, Vector2.UP, Vector2(200, 40))).is_false()
	for k in 2:
		assert_float(absf(rad_to_deg(Vector2.UP.angle_to(s.side_dir(Vector2.UP, k)))) + s.side_deg * 0.5 + rad_to_deg(0.1)).is_less(90.0)
	var hit := func(at: Vector2, t: float) -> bool: return YiCrescentFx.touches_rows(s, Vector2.ZERO, Vector2.UP, 34, 1.6, t, at, 14.0)
	assert_bool(hit.call(Vector2(0, -720), 1.55)).is_true()
	assert_bool(hit.call(Vector2(0, -720), 0.3)).is_false()
	assert_bool(hit.call(Vector2(0, 60), 1.55)).is_false()
	assert_bool(hit.call(Vector2(560, -300), 1.55)).is_false()  # 그린 폭 밖


## 번지는 바람 (38 검토): 그린 반원의 어디에 닿든 맞는다 (다 채운 줄 수). 막타의 흰 줄도 바로 옆까지 감는 반원이라 그림이 안 간 옆이 맞지 않는다.
func test_spread_hits_where_it_is_drawn() -> void:
	var s := _storm(800.0, 179.0)
	s.side_cuts = 8
	var l := s.look.crescent
	var r := 10
	for j in 4:
		var p := YiCrescentFx._row(s, l, Vector2.ZERO, Vector2.UP, j, r)
		for q: Vector2 in l.arc_front(p[0], p[1], Vector2.UP * float(p[4]) * (p[0] as Vector2).distance_to(p[1]), true):
			assert_float(q.length()).is_between(l.wrap_half[j] * 0.88, l.wrap_half[j] * 1.02)  # 원호의 모든 점이 거의 같은 거리 = 반원
			assert_float(q.y).is_less(l.wrap_half[j] * 0.05)
	var g := YiFinalWave.shape(s, Vector2.UP)
	var end := asin(minf(float(g[1]) * 0.5 / float(g[2]), 0.9999))
	var tip := Vector2(sin(end) * float(g[2]), -(s.radius - float(g[2]) + float(g[2]) * cos(end)))  # 길이 끝에서 그린 줄의 오른쪽 끝
	assert_float(rad_to_deg(Vector2.UP.angle_to(tip))).is_greater(85.0)


## 닿는 끝이 길어져도 줄 한 획은 row_most를 안 넘고, 앞날은 넓히기 전 자리 그대로다 (38).
func test_rows_never_grow_past_the_longest_stroke() -> void:
	var s := _storm(800.0, 78.0)
	var l := s.look.crescent.duplicate() as YiCrescentData
	var fronts: Array[float] = []
	for most: float in [l.row_most, 9999.0]:
		l.row_most = most
		for j in 9:
			var g := YiCrescentFx._row(s, l, Vector2.ZERO, Vector2.UP, j, 9)
			var chord := (g[0] as Vector2).distance_to(g[1])
			assert_float(chord).is_less_equal(most + 0.5)
			if j == 8:
				fronts.append(-((g[0] as Vector2) + (g[1] as Vector2)).y * 0.5 + YiStormRows.SAG * chord)
	assert_float(absf(fronts[0] - fronts[1])).override_failure_message(str(fronts)).is_less(8.0)


## 긴 칼바람 30도 (38): 획들은 굵기까지 더해 맞는 부채를 채우고 그 밖으로 안 나간다. 이어진 셋은 늘 다른 자리.
func test_long_strokes_fill_the_fan_and_stay_inside() -> void:
	var s := _storm(940.0, 29.64)
	s.line_k = 1
	var l := s.look.crescent
	for seen: float in [540.0, INF]:
		var widest := [0.0, 0.0]
		for j in 12:
			var p := YiStormRows.long_at(s, l, Vector2.ZERO, Vector2.UP, j, 12, 1.79, 1.8, seen, l.long_px)
			for u: float in [0.5, 0.6, 0.7, 0.8]:
				for e: float in [-l.long_ink, l.long_ink]:
					var q: Vector2 = (p[0] as Vector2).lerp(p[1], u) + ((p[1] as Vector2) - p[0]).normalized().orthogonal() * float(p[3]) * e * (1.0 if u <= 0.7 else 0.8)
					var a := rad_to_deg(Vector2.UP.angle_to(q))
					assert_float(absf(a)).override_failure_message("줄 %d 몫 %.1f 각 %.1f" % [j, u, a]).is_less(29.64 * 0.5 + 2.5)
					widest[0 if a < 0.0 else 1] = maxf(widest[0 if a < 0.0 else 1], absf(a))
		for w: float in widest:
			assert_float(w).override_failure_message(str(widest)).is_greater(29.64 * 0.5 - 1.5)
	for j in 4:
		var at := [l.long_fan[j % 4], l.long_fan[(j + 1) % 4], l.long_fan[(j + 2) % 4]]
		assert_float(minf(minf(absf(at[0] - at[1]), absf(at[1] - at[2])), absf(at[0] - at[2]))).is_greater(0.6)


## 번지는 바람: 180도로 넓혀도 옆 칼 둘이 정면에서 겹친다 (넓어졌다고 대장이 덜 맞지 않게, 38).
func test_spread_side_cuts_still_cross_in_front() -> void:
	var pool := load("res://data/upgrades/yi_sun_sin_major.tres") as UpgradePool
	var triple: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_triple")[0]
	for wide: Vector2 in [Vector2(700, 80), Vector2(800, 78)]:
		var s := _storm(wide.x, wide.y)
		for m in triple.chosen_mods:
			if m.property == &"side_at" or m.property == &"side_deg":
				s.set(m.property, float(s.get(m.property)) + m.value)
			elif m.property == &"cone_add":
				s.cone_deg += m.value
		assert_float(s.cone_deg).is_between(178.0, 182.0)
		for k in 2:
			var a := absf(rad_to_deg(Vector2.UP.angle_to(s.side_dir(Vector2.UP, k))))
			assert_float(a).is_equal_approx(32.0, 0.1)
			assert_float(s.side_deg * 0.5 - a).is_greater(0.0)


## 물결 탄 칼바람 (39): 부른 물결만 두껍고 진하다. 모든 물결은 그어지는 동안 떠난 쪽이 뭉툭하지 않고, 다 그어지면 그림 그대로.
func test_the_called_wave_is_thicker_and_every_wave_starts_like_a_brush_tip() -> void:
	var l := _storm(400.0, 100.0).look.crescent
	var n := auto_free(YiBowStroke.new()) as YiBowStroke
	n.cres_th = 60.0
	n.cres_shade = Color(0, 0, 0, 0.9)
	YiStormRows.called(n, l)
	assert_float(n.cres_th).is_greater(70.0)
	assert_float(n.cres_shade.a).is_equal(1.0)
	n.cres_root = l.brush_root
	for k: float in [0.2, 0.5, 0.75]:
		var was := 0.0
		for i in 11:
			var w := YiStormRows.root_k(i / 10.0, k, n.cres_root)
			assert_float(w).is_greater_equal(was)
			was = w
		assert_float(YiStormRows.root_k(0.0, k, n.cres_root)).is_less(0.1)
		assert_float(was).is_equal(1.0)
	for u: float in [0.0, 0.3, 1.0]:
		assert_float(YiStormRows.root_k(u, 1.0, n.cres_root)).is_equal(1.0)
	assert_float(YiStormRows.root_k(0.0, 0.5, 0.0)).is_equal(1.0)
