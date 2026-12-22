extends GdUnitTestSuite
## 적 예고 그림새 (TelegraphStyleData·TelegraphPaint, 사용자 2026-11-26 "테두리가 쨍한 게 문제"): 기본은 (바) 먹 붓 테 + 먹 번짐 채움,
## 인주색은 적 위험 계열 그대로 (색 규칙), 세 그림새 모두 원·부채·띠를 오류 없이 그린다.

var _drawn := 0


func after_test() -> void:
	TelegraphStyleData.default().look = TelegraphStyleData.BRUSH_WASH


func test_default_is_ink_bleed_and_seal_stays_enemy_red() -> void:
	var s := TelegraphStyleData.default()
	assert_int(s.look).is_equal(TelegraphStyleData.BRUSH_WASH)
	for c: Color in [s.seal_bright, s.seal_dull]:  # 인주 계열 (test_color_rules와 같은 범위): 적 위험 전용 색
		assert_bool(c.r >= 0.6 and c.g <= 0.35 and c.b <= 0.3).is_true()
	assert_float(s.seal_dull.s).is_less(s.seal_bright.s)  # (바)는 덜 쨍하다
	s.look = TelegraphStyleData.NOW
	assert_that(s.seal()).is_equal(s.seal_bright)
	s.look = TelegraphStyleData.BRUSH_WASH
	assert_float(s.rim_tint).is_less(s.fill_tint)  # 테는 채움보다 덜 붉다 (사용자: 테 30%·채움 70%)
	var plain := s.fill_tint
	s.fill_tint = 0.0
	assert_that(s.fill_color()).is_equal(s.ink_color)
	s.fill_tint = 1.0
	assert_that(s.fill_color()).is_equal(s.seal_dull)
	s.fill_tint = plain


## 어두운 바닥 (한산 갑판)에선 붓 테 밑획을 키운다: 바닥 밝기는 무대 floor_base로.
func test_dark_floor_by_stage() -> void:
	var s := TelegraphStyleData.default()
	var hansan := load("res://data/stages/hansan_1592.tres") as StageTheme
	var chochung := load("res://data/stages/chochungdo.tres") as StageTheme
	TelegraphStyleData.floor_luma = hansan.floor_base.get_luminance()
	assert_bool(s.dark_floor()).is_true()
	TelegraphStyleData.floor_luma = chochung.floor_base.get_luminance()
	assert_bool(s.dark_floor()).is_false()
	TelegraphStyleData.floor_luma = 1.0


## 붓 테의 끊김·굵기는 자리마다 고정 (프레임마다 같은 모양 — 깜빡이지 않게).
func test_brush_pattern_is_stable() -> void:
	for i in 20:
		assert_float(TelegraphPaint._hash(i, 3.0)).is_equal(TelegraphPaint._hash(i, 3.0))
		assert_float(TelegraphPaint._hash(i, 3.0)).is_between(0.0, 1.0)


func test_every_look_draws_all_shapes() -> void:
	var node := Node2D.new()
	add_child(node)
	node.draw.connect(func() -> void:
		for flash in [false, true]:
			TelegraphPaint.circle(node, Vector2.ZERO, 120.0, 0.5, flash, true, true, 3.0)
			TelegraphPaint.cone(node, Vector2.ZERO, 0.0, 0.8, 180.0, 0.5, flash, true, true)
			TelegraphPaint.band(node, Vector2.ZERO, Vector2(300, 0), Vector2(0, 40), 0.5, flash, true, true)
			TelegraphPaint.circle(node, Vector2.ZERO, 120.0, 0.0, flash, true, false, 4.0)  # 차오름 0 (번짐 시작 크기)
		_drawn += 1)
	for look in [TelegraphStyleData.NOW, TelegraphStyleData.BRUSH_WASH]:
		TelegraphStyleData.default().look = look
		var before := _drawn
		node.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_int(_drawn).is_greater(before)
	node.queue_free()


## 라 (2026-12-02, 기술 4단계에 묻히는 예고): 붓 테가 '넓은 종이 테 → 인주 띠 → 먹 획' 세 겹, 모두 한 삼각형 묶음 (그리기 호출 그대로).
func test_two_tone_rim_is_on_and_stays_one_batch() -> void:
	var s := TelegraphStyleData.default()
	assert_float(s.halo_alpha).is_greater(0.5)
	assert_float(s.seal_band_width).is_greater(0.0)
	var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, 120.0, 0.0, s)
	var on := TelegraphPaint._brush(pts, s, false, false, 3.0)
	var keep := [s.halo_alpha, s.seal_band_width]
	s.halo_alpha = 0.0
	s.seal_band_width = 0.0
	var off := TelegraphPaint._brush(pts, s, false, false, 3.0)
	s.halo_alpha = keep[0]
	s.seal_band_width = keep[1]
	TelegraphPaint.clear_cache()
	var core_n := pts.size() * 2  # 속심 붓 획 (끊김 없이 한 바퀴, 2026-12-03)은 두 쪽 다 같은 수
	assert_int((on[1] as PackedVector2Array).size() - core_n).is_equal(((off[1] as PackedVector2Array).size() - core_n) * 3 / 2)  # 세 겹 = 두 겹의 1.5배 점
	var cols: PackedColorArray = on[2]
	var has_seal := false
	var has_halo := false
	for c in cols:
		has_seal = has_seal or c.is_equal_approx(Color(s.seal_bright, s.seal_band_alpha))
		has_halo = has_halo or (c.is_equal_approx(Color(Ink.PAPER, c.a)) and c.a >= s.halo_alpha - 0.001)
	assert_bool(has_seal).is_true()  # 빨강은 적 예고 인주색 그대로
	assert_bool(has_halo).is_true()


## 라 고침 (사용자 2026-12-02): 인주 띠는 판정 경계 안쪽에만 (바깥 번짐 없음), 피해 없는 띠(harm false)엔 인주 띠 없음.
func test_seal_band_stays_inside_and_skips_harmless() -> void:
	var s := TelegraphStyleData.default()
	var seal := Color(s.seal_bright, s.seal_band_alpha)
	var r := 120.0
	var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, r, 0.0, s)
	var e := TelegraphPaint._brush(pts, s, false, false, 3.0)
	var bp: PackedVector2Array = e[1]
	var bc: PackedColorArray = e[2]
	var n := 0
	for i in bp.size():
		if bc[i].is_equal_approx(seal):
			n += 1
			var p := bp[i]
			var d := Vector2(p.x, p.y / TelegraphPaint.squash()).length()  # 납작한 원을 둥글게 되돌린 거리
			assert_float(d).override_failure_message("seal vertex outside: %s" % p).is_less_equal(r + 0.5)
	assert_int(n).is_greater(0)
	# 띠 (길이 300·반폭 40) · 부채 (반지름 180·반각 0.8): 판정 모양 그대로 (그린 가장자리는 손떨림만큼 출렁여도 판정은 곧다)
	var band := TelegraphPaint._brush(TelegraphPaint._rim_pts(TelegraphPaint.Rim.BAND, 300.0, 40.0, s), s, false, false, 7.0)
	for i in (band[1] as PackedVector2Array).size():
		if (band[2] as PackedColorArray)[i].is_equal_approx(seal):
			var p: Vector2 = (band[1] as PackedVector2Array)[i]
			var wob := TelegraphPaint.BAND_WOBBLE + 0.1  # 그린 가장자리 손떨림 허용 (판정 경계에서 이 안)
			assert_bool(p.x >= -wob and p.x <= 300.0 + wob and absf(p.y) <= 40.0 + wob).override_failure_message("band seal outside: %s" % p).is_true()
	var cone := TelegraphPaint._brush(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CONE, 180.0, 0.8, s), s, false, false, 5.0)
	for i in (cone[1] as PackedVector2Array).size():
		if (cone[2] as PackedColorArray)[i].is_equal_approx(seal):
			var p: Vector2 = (cone[1] as PackedVector2Array)[i]
			assert_float(p.length()).override_failure_message("cone seal past radius: %s" % p).is_less_equal(180.5)
			if p.length() > 20.0:  # 꼭지 가까이는 각도가 의미 없다
				var side := minf(absf(p.angle() - 0.8), absf(p.angle() + 0.8))
				var over := p.length() * sin(side) if absf(p.angle()) > 0.8 else 0.0  # 옆변 밖으로 나간 거리 (px)
				assert_float(over).override_failure_message("cone seal outside side: %s" % p).is_less_equal(0.5)
	var harmless := TelegraphPaint._brush(pts, s, false, false, 3.0, false)
	for col in (harmless[2] as PackedColorArray):
		assert_bool(col.is_equal_approx(seal)).is_false()


## 안쪽 판정은 넓이 부호로: 아주 넓은 부채(330°)·온 바퀴·원·띠 모두 수직이 안쪽 (검토 2026-12-02).
func test_inward_sign_for_wide_cones() -> void:
	var s := TelegraphStyleData.default()
	for half in [0.8, 1.2, deg_to_rad(165.0), PI]:
		var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.CONE, 180.0, half, s)
		var sign := TelegraphPaint._inward(pts)
		var i := 1  # 호 위의 점 (가장 먼 점, 양 끝 제외)
		for j in range(1, pts.size() - 1):
			if pts[j].length() > pts[i].length():
				i = j
		var d := (pts[i + 1] - pts[i - 1]).normalized()
		var toward := pts[i] + d.orthogonal() * sign * 5.0
		assert_float(toward.length()).override_failure_message("half %.2f" % half).is_less(pts[i].length())


## 판정 경계 속심은 매끈한 꺾은선(draw_polyline) 대신 같은 묶음의 붓 획 (2026-12-03 그림 검사 '매끈한 원'): 마지막 겹이 한지색 속심.
func test_core_line_is_a_brush_stroke_in_the_batch() -> void:
	var s := TelegraphStyleData.default()
	var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, 120.0, 0.0, s)
	var e := TelegraphPaint._brush(pts, s, false, false, 3.0)
	assert_int(e.size()).is_equal(4)  # 삼각형 묶음만 (꺾은선 점·색·굵기 없음)
	var cols: PackedColorArray = e[2]
	var last := cols[cols.size() - 1]
	assert_bool(Color(last, 1.0).is_equal_approx(Color(Ink.PAPER, 1.0))).is_true()
	# 마른 붓 (12-07 그림 검사 '매끈한 흰 타원'): 속심 진하기가 core_alpha × CORE_DRY_MIN~1 사이에서 들쭉날쭉
	var lo := 1.0
	var hi := 0.0
	for k in pts.size() * 2:
		var a := cols[cols.size() - 1 - k].a
		lo = minf(lo, a)
		hi = maxf(hi, a)
	assert_float(lo).is_greater_equal(s.core_alpha * TelegraphPaint.CORE_DRY_MIN - 0.001)
	assert_float(hi).is_less_equal(s.core_alpha + 0.001)
	assert_float(hi - lo).is_greater(s.core_alpha * 0.2)
	var src := FileAccess.get_file_as_string("res://scripts/combat/telegraph_paint.gd")
	assert_bool(src.contains("c.draw_polyline(e[")).is_false()
	# 속심 = 마지막 2×점 수 꼭짓점: 쌍의 가운데가 판정 경계 점 그대로, 이음매에서도 가늘어지지 않음 (검토: 끝 가늘어짐·그림 끝 열)
	var bp: PackedVector2Array = e[1]
	var bu: PackedVector2Array = e[3]
	var base := bp.size() - pts.size() * 2
	var min_w := s.core_width * TelegraphPaint.CORE_BRUSH_K * (1.0 - s.brush_jitter * 0.5) - 0.01
	for j in pts.size():
		var a := bp[base + j * 2]
		var b := bp[base + j * 2 + 1]
		assert_vector((a + b) * 0.5).is_equal_approx(pts[j], Vector2(0.01, 0.01))
		assert_float(a.distance_to(b)).override_failure_message("core thin at %d" % j).is_greater_equal(min_w)
		assert_float(bu[base + j * 2].x).is_between(0.25, 0.65)
	TelegraphPaint.clear_cache()
