class_name TelegraphPaint
extends RefCounted
## 적 근접 예고 영역 그리기 (EnemyArt.telegraph_part가 부른다): 원(SLAM·SHOCKWAVE)·부채(CONE)·띠(CHARGE·PULL·THRUST).
## 그림새는 TelegraphStyleData.look — (가) 지금 / (바) 먹 붓 테 + 먹 번짐 (테·채움 인주 비율은 값).
## 붓 테: 판정 경계를 따라 짧은 붓 획(InkPaint.EDGE 그림)을 이어 긋되 굵기가 들쭉날쭉하고 군데군데 끊긴다 (마른 붓).
## 그 아래 한지색 밑획(어두운 바닥), 위에 가는 속심 — 속심이 가장 또렷한 선이고 판정 경계 위다 (보이는 가장자리 = 맞는 가장자리, 띠·부채는 BAND_WOBBLE px 안에서 출렁).
## 모양·크기는 공격 데이터 그대로. c는 적과 같은 좌표계. 채움(FILL)은 바닥, 테(RIM)는 TelegraphRim 층 (z 22).

const SQUASH := 0.6  # 옛 눌림 (지금 기본값). 그리는 쪽은 squash() — TelegraphStyleData.circle_squash (12-22)
## 번짐 결 채움: 먹 번짐 사각 그림의 가운데만 쓴다 (가장자리 흐림 없이 결만).
const GRAIN_UV := Rect2(0.08, 0.2, 0.84, 0.6)
## 붓 테 모양 묶음 (테 모양 하나 = 삼각형 묶음, 속심 붓 획 포함): 예고마다 매 프레임 다시 만들면 스크립트 시간이 크다
## (예고 하나 약 0.3ms, 2026-11-26 test_telegraph_cost). 모양(종류·크기)·번쩍임·어두운 바닥·테 인주가 같으면 다시 쓴다.
## 모양은 제자리(원점·0도)로 만들어 두고 draw_set_transform으로 옮겨 그린다.
const CACHE_MAX := 256
enum Rim { CIRCLE, CONE, BAND }
static var _cache := {}
## 지금 그리는 예고의 적장 표시 (EnemyArt.telegraph_part가 그리기 전 owner()로 넣고 끝나면 비운다):
## 큰 공격이면 굵고 길게 이어진 획, 주인 등급(0 없음·1 정예·2 중간 우두머리)이면 바깥에 등급 색 테.
static var _big := false
static var _owner := 0
static var near := 0  # 곧 맞을 예고의 테 세기 (TellFirst.near: 1 굵게, 2 치기 직전 획을 일찍). 안쪽으로만 굵어진다

## 그리기 전 적장 표시 넣기 (big = 큰 공격, owner = CommanderKit.Tier 값). 끝나면 owner(false, 0).
static func owner(big: bool, tier: int) -> void:
	_big = big
	_owner = tier


## 원·고리 예고 세로 눌림 (TelegraphStyleData.circle_squash, 1 = 둥글게 = 판정 모양).
static func squash() -> float:
	return TelegraphStyleData.default().circle_squash


static func circle(c: CanvasItem, center: Vector2, radius: float, k: float, flash: bool, fill: bool, rim: bool, seed: float, stamp := true) -> void:
	var s := TelegraphStyleData.default()
	if s.look == TelegraphStyleData.NOW:
		if fill:
			Ink.blob(c, center, radius * k, _now_fill(s, k, flash), seed, 0.06, s.circle_squash)
		if rim:
			Ink.ring(c, center, radius, 4.0, _now_edge(s, flash), s.circle_squash)
		return
	if fill:
		_ellipse_wash(c, center, radius, Color(Ink.PAPER, s.paper_under_alpha))
		_ellipse_wash(c, center, radius * _bleed(s, k), Color(s.fill_color(), _ink_alpha(s, k)))  # 가운데서 번진다
	if rim:
		_rim(c, Rim.CIRCLE, radius, s.circle_squash, center, 0.0, s, flash, seed)  # b = 눌림 (원 점엔 안 쓰고 묶음 열쇠만)
		if stamp:  # 떨어지는 추(SlamWeight)가 있으면 낙관 대신 추가 친다
			_stamp(c, center + Vector2(cos(-0.8), sin(-0.8) * s.circle_squash) * radius, s, k, flash)


## 부채: origin에서 aim 방향 a0, 반각 half, 반지름 radius.
static func cone(c: CanvasItem, origin: Vector2, a0: float, half: float, radius: float, k: float, flash: bool, fill: bool, rim: bool) -> void:
	var s := TelegraphStyleData.default()
	if s.look == TelegraphStyleData.NOW:
		var full := TelegraphGeom.sector(origin, a0, half, radius)
		if fill:
			c.draw_colored_polygon(full, _now_fill(s, k, flash))
		if rim:
			full.append(full[0])
			c.draw_polyline(full, _now_edge(s, flash), 4.0)
		return
	if fill:  # 한지색 밑칠 전체 + 적 쪽(원점)에서 번지는 먹 = 같은 모양을 줄여 그림
		_fill(c, Rim.CONE, radius, half, origin, a0, Vector2.ONE, Color(Ink.PAPER, s.paper_under_alpha))
		var g := _bleed(s, k)
		_fill(c, Rim.CONE, radius, half, origin, a0, Vector2(g, g), Color(s.fill_color(), _ink_alpha(s, k)))
	if rim:
		_rim(c, Rim.CONE, radius, half, origin, a0, s, flash, 5.0)
		_stamp(c, origin + Vector2.from_angle(a0) * radius, s, k, flash)


## 띠: back → front (가운데 줄), 폭의 반 n (수직 벡터). harm = false(피해 없는 띠, 우두머리 쫓기 돌진)면 인주 띠를 빼고 먹 테만.
static func band(c: CanvasItem, back: Vector2, front: Vector2, n: Vector2, k: float, flash: bool, fill: bool, rim: bool,
		harm: bool = true, thin: bool = false) -> void:
	var s := TelegraphStyleData.default()
	if thin and s.look != TelegraphStyleData.NOW:  # 겹친 졸병 띠 중 뒤에 칠 것: 채움·낙관 없이 작은 먹 붓 토막 (TelegraphThin)
		if rim:
			_rim(c, Rim.BAND, back.distance_to(front), n.length(), back, (front - back).angle(), s, false, 7.0, harm, true)
		return
	if s.look == TelegraphStyleData.NOW:
		var full := PackedVector2Array([back + n, front + n, front - n, back - n])
		if fill:
			c.draw_colored_polygon(full, _now_fill(s, k, flash))
		if rim:
			full.append(back + n)
			c.draw_polyline(full, _now_edge(s, flash), 4.0)
		return
	if fill:  # 뒤(적 쪽)에서 앞으로 번진다 = 길이만 줄여 그림
		var ang := (front - back).angle()
		var len := back.distance_to(front)
		_fill(c, Rim.BAND, len, n.length(), back, ang, Vector2.ONE, Color(Ink.PAPER, s.paper_under_alpha))
		_fill(c, Rim.BAND, len, n.length(), back, ang, Vector2(_bleed(s, k), 1.0), Color(s.fill_color(), _ink_alpha(s, k)))
	if rim:
		_rim(c, Rim.BAND, back.distance_to(front), n.length(), back, (front - back).angle(), s, flash, 7.0, harm)
		_stamp(c, front, s, k, flash)


## 지옥 방향 틀기 신호 (BossHell): 몸 가장자리에서 새 방향으로 붓 한 획(stroke px) + 그 끝에 붓 화살촉 (예고 끝 도장 크기 scale배) —
## '여기로 돌아섰다'를 화살처럼. 맞기 직전 번쩍(채움·테두리 밝게)과 모양이 다르다.
## 진하기는 따로 받는다 (예고 끝 도장 stamp_flash_alpha는 출시 그림새에서 0 = 꺼짐 — 그걸 빌려 쓰다 꺾임 신호가 투명했다).
static func turn_stamp(c: CanvasItem, at: Vector2, scale: float, dir: Vector2 = Vector2.ZERO, stroke: float = 0.0, alpha: float = 0.95) -> void:
	var s := TelegraphStyleData.default()
	var px := s.stamp_px * scale
	if stroke > 0.0 and dir != Vector2.ZERO:
		Ink.stroke(c, at - dir * stroke, at - dir * px * 0.5, px * 0.32, Color(s.seal_bright, alpha))
	# 끝은 붓 화살촉 두 획 (새 방향으로, 밝은 인주) — 예전 둥근 인장 덩어리는 기본 도형이라 뺌 (사용자 12-14 '빨간 인장 덩어리')
	InkPaint.stamp(c, InkPaint.ARROW_HEAD, at, dir.angle() if dir != Vector2.ZERO else 0.0, Vector2(px * 1.3, px * 1.27), Color(s.seal_bright, alpha))


static func _bleed(s: TelegraphStyleData, k: float) -> float:
	return lerpf(s.bleed_start, 1.0, clampf(k, 0.0, 1.0))


static func _ink_alpha(s: TelegraphStyleData, k: float) -> float:
	return minf(lerpf(s.ink_alpha.x, s.ink_alpha.y, clampf(k, 0.0, 1.0)) * TelegraphStyleData.stage_fill_mult, 0.9)


## 먹 번짐 원판을 바닥 원근으로 납작하게 (가장자리가 번진 그림, InkPaint.WASH).
static func _ellipse_wash(c: CanvasItem, center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.5:
		return
	c.draw_texture_rect(InkPaint.WASH, Rect2(center - Vector2(radius, radius * squash()), Vector2(radius, radius * squash()) * 2.0), false, col)


## 붓 테 하나를 at·angle에 그린다 (묶음은 _cache에서, 없으면 만든다). a·b: 원 = 반지름·- / 부채 = 반지름·반각 / 띠 = 길이·반폭.
## 그리기 호출: 붓 획 묶음 하나 (속심도 같은 묶음, 2026-12-03).
static func _rim(c: CanvasItem, kind: Rim, a: float, b: float, at: Vector2, angle: float, s: TelegraphStyleData, flash: bool,
		seed: float, harm: bool = true, thin: bool = false) -> void:
	var dark := s.dark_floor()
	var look := ((roundi(s.rim_tint * 1000.0) * 4 + int(flash) + 2 * int(dark)) * 4 + kind) * 2 + int(harm)  # 0 이상 (채움 키는 음수)
	var mark := 0 if thin else _owner * 2 + int(_big)  # 적장 표시 (큰 공격·주인 테)
	var key := Vector4i(roundi(a), roundi(b * 100.0), roundi(seed), ((look * 2 + int(thin)) * 6 + mark) * 3 + near)
	var e: Array = _cache.get(key, [])
	if e.is_empty():
		if _cache.size() >= CACHE_MAX:
			_cache.clear()
		if thin:  # 겹친 졸병 띠: 작은 먹 붓 토막, 판정 안쪽으로만 (TelegraphThin, 12-22)
			e = TelegraphThin.build(TelegraphThin.band_pts(a, b, s.seg_px) if kind == Rim.BAND else _rim_pts(kind, a, b, s), s, seed)
		else:
			e = _brush(_rim_pts(kind, a, b, s), s, flash, dark, seed, harm, _big, _owner)
		_cache[key] = e
	c.draw_set_transform(at, angle, Vector2.ONE)
	if not (e[0] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), e[0], e[1], e[2], e[3], PackedInt32Array(),
			PackedFloat32Array(), InkPaint.EDGE.get_rid())
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 채움 한 겹: 제자리 모양(부채·띠, 번짐 결 그림 좌표 포함)을 묶음에서 꺼내 at·angle·scale로 그린다 (그리기 호출 하나).
static func _fill(c: CanvasItem, kind: Rim, a: float, b: float, at: Vector2, angle: float, scale: Vector2, col: Color) -> void:
	var key := Vector4i(roundi(a), roundi(b * 100.0), 0, -1 - kind)  # 크기는 칸을 따로 (한 수로 더하면 서로 겹친다)
	var e: Array = _cache.get(key, [])
	if e.is_empty():
		if _cache.size() >= CACHE_MAX:
			_cache.clear()
		var step := TelegraphStyleData.default().seg_px
		var pts := _cone_pts(a, b, step) if kind == Rim.CONE else _band_pts(a, b, step)
		pts.remove_at(pts.size() - 1)  # 닫는 점은 첫 점과 같다 (채움 삼각분할용)
		e = [pts, _grain_uvs(pts), Geometry2D.triangulate_polygon(pts)]  # 삼각 나누기도 한 번만 (draw_polygon은 그릴 때마다 나눈다)
		_cache[key] = e
	c.draw_set_transform(at, angle, scale)
	if not (e[2] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), e[2], e[0], PackedColorArray([col]), e[1], PackedInt32Array(),
			PackedFloat32Array(), InkPaint.WASH_RECT.get_rid())
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 제자리 판정 경계 점 (붓 획 한 토막 길이 seg_px마다).
static func _rim_pts(kind: Rim, a: float, b: float, s: TelegraphStyleData) -> PackedVector2Array:
	match kind:
		Rim.CIRCLE:
			var n := maxi(24, int(TAU * a * 0.8 / s.seg_px))
			var pts := PackedVector2Array()
			for i in n + 1:
				var t := TAU * i / n
				pts.append(Vector2(cos(t), sin(t) * s.circle_squash) * a)
			return pts
		Rim.CONE:
			return _cone_pts(a, b, s.seg_px)
		_:
			return _band_pts(a, b, s.seg_px)


## 띠의 붓 가장자리: 곧은 네모 대신 손으로 그은 듯 살짝 출렁인다 (채움·테·속심이 같은 점을 쓴다).
## 출렁임은 min(BAND_WOBBLE, 반폭×0.12)px 안이라 판정 경계에서 그 이상 벗어나지 않는다. 모서리는 그대로.
const BAND_WOBBLE := 3.5


static func _band_pts(a: float, b: float, step: float) -> PackedVector2Array:
	var base := TelegraphGeom.dense(PackedVector2Array([Vector2(0, b), Vector2(a, b), Vector2(a, -b), Vector2(0, -b), Vector2(0, b)]), step * 0.75)
	var amp := minf(BAND_WOBBLE, b * 0.12)
	var out := PackedVector2Array()
	for i in base.size():
		var p := base[i]
		var corner := (is_equal_approx(p.x, 0.0) or is_equal_approx(p.x, a)) and is_equal_approx(absf(p.y), b)
		if not corner:
			var w := (_wave(i, b + 3.0, 1.35) - 0.5) * 2.0 * amp
			if is_equal_approx(absf(p.y), b):  # 긴 두 변: 위아래로
				p.y += w
			else:  # 두 끝: 앞뒤로
				p.x += w
		out.append(p)
	return out


## 부채의 붓 가장자리: 띠와 같은 출렁임. 두 옆변은 옆으로, 호는 안팎으로. 꼭짓점 셋은 판정 그대로.
## 꼭지 가까이는 두 옆변이 서로 넘지 않게 출렁임을 줄인다.
## 온 바퀴(회전 베기)는 옆변 없이 둥근 테만 — 겹친 옆변이 있으면 채움 삼각분할이 실패하고 살 하나가 그어진다.
static func _cone_pts(radius: float, half: float, step: float) -> PackedVector2Array:
	var ring := half > PI - 0.01
	var base: PackedVector2Array
	if ring:  # 판정 원 위에 바로 촘촘히 (부채의 16마디를 그대로 쓰면 마디 가운데가 몇 px 안으로 들어간다)
		var n := maxi(24, int(TAU * radius / (step * 0.75)))
		for i in n + 1:
			base.append(Vector2.from_angle(TAU * i / n) * radius)
	else:
		var full := TelegraphGeom.sector(Vector2.ZERO, 0.0, half, radius)
		full.append(Vector2.ZERO)
		base = TelegraphGeom.dense(full, step * 0.75)
	var spread := absf(sin(half))  # 두 옆변이 벌어진 정도 (온 바퀴면 0 = 옆변은 곧게)
	var amp := minf(BAND_WOBBLE, radius * 0.12)
	var out := PackedVector2Array()
	for i in base.size():
		var p := base[i]
		var d := p.length()
		var side := not ring and absf(absf(p.angle()) - half) < 0.001
		var corner := d < 0.01 or (side and d > radius - 0.01)
		if not corner:
			var w := (_wave(i, radius + 3.0, 1.35) - 0.5) * 2.0
			if side:
				p += p.orthogonal() / d * w * minf(amp, d * spread * 0.5)
			else:
				p += p / d * w * amp
		out.append(p)
	if ring:
		out[out.size() - 1] = out[0]  # 이음새
	return out


## 마른 붓 테 묶음: pts(판정 경계를 따라 촘촘한 점)를 짧은 붓 획으로. 끊김·굵기는 자리마다 고정 (프레임마다 같은 모양).
## [삼각형 번호, 점, 색, 그림 좌표]. 겹: 종이 밑획(라: halo_*) → 인주 띠(라) → 먹 획 → 속심 (판정 경계 위 끊김 없는 가는 붓 획).
static func _brush(pts: PackedVector2Array, s: TelegraphStyleData, flash: bool, dark: bool, seed: float, harm: bool = true,
		big := false, tier := 0, hole := false) -> Array:
	var first := 0 if big else near
	var w0 := s.brush_width * (s.big_width_mult if big else 1.0) * (s.flash_width_mult if flash else 1.0)  # 예전 굵기 = 바깥 가장자리가 따르는 굵기
	var w := w0 if first == 0 else w0 + TellFirst.grow(pts, w0 * (s.first_width * (s.flash_width_mult if first == 2 and not flash else 1.0) - 1.0))
	flash = flash or first == 2
	var ins := _inward(pts) * (-1.0 if hole else 1.0) * (w - w0) * (0.5 + s.brush_jitter * 0.25)  # 굵어진 몫은 모두 맞는 자리 쪽으로 (hole = 고리의 안 테: 바깥이 맞는 자리)
	var col := Color(s.ink_color.lerp(s.seal_dull, s.rim_tint), s.flash_alpha if flash else s.brush_alpha)
	# 어두운 바닥: 한지색 밑획·속심을 키워 먹 선을 띄운다
	var under := Color(Ink.PAPER, s.dark_under_alpha if dark else s.under_alpha)
	var extra := s.dark_under_extra if dark else s.under_extra
	if s.halo_alpha > 0.0:  # 라: 바닥과 상관없이 넓고 진한 종이 테 (기술 효과 위에서도 먹 선이 뜬다)
		under = Color(Ink.PAPER, maxf(under.a, s.halo_alpha))
		extra = maxf(extra, s.halo_extra)
	var oc := Color(s.elite_rim if tier == 1 else s.mid_rim, s.owner_rim_alpha)
	if tier > 0:  # 적장: 한지 밑획도 주인 색 (크림 밑획이 횃불 빛과 섞여 금빛으로 읽히던 것, Codex 12-10)
		under = Color(oc, under.a)
	var gaps := s.gap_rate * (0.3 if flash else 1.0) * (s.big_gap_mult if big else 1.0)  # 짙어질 땐·큰 공격은 끊김이 줄어든다 (길게 이어진 획)
	var runs: Array = []  # 끊기지 않은 토막 묶음 [시작, 끝] (점 번호)
	var start := -1
	for i in pts.size() - 1:
		var on := _wave(i, seed + 31.0, 0.33) >= gaps  # 끊김은 몇 토막씩 이어서 (마른 붓이 뜨는 자리)
		if on and start < 0:
			start = i
		elif not on and start >= 0:
			runs.append([start, i])
			start = -1
	if start >= 0:
		runs.append([start, pts.size() - 1])
	# 밑획과 먹 획을 모두 삼각형 하나의 묶음으로 (GL 호환 렌더러는 다각형을 묶지 않아 토막마다 그리기 호출이 하나씩 든다
	# — InkBatch #235와 같은 까닭). 넣은 차례 = 그리는 차례라 밑획이 먼저 깔린다. 그림은 붓 획 한 장 (InkPaint.EDGE).
	var bp := PackedVector2Array()
	var bc := PackedColorArray()
	var bu := PackedVector2Array()
	var bi := PackedInt32Array()
	for r in runs:
		_ribbon(bp, bc, bu, bi, pts, r[0], r[1], w + extra, under, s, seed, ins)
	if s.seal_band_width > 0.0 and harm:  # 라: 먹 획 안쪽 인주 띠 (판정 경계 밖으로 번지지 않게 안쪽으로만, 피해 있는 예고만)
		var seal := Color(s.seal_bright, minf(s.seal_band_alpha * (1.3 if flash else 1.0), 1.0))
		var bw := w * 0.5 + s.seal_band_width  # 경계에서 안쪽으로 이만큼 (먹 획 안쪽 반이 그 위를 덮고 seal_band_width만 남는다)
		var shift := _inward(pts) * bw * BAND_HALF_MAX + ins  # 굵기 출렁임이 커도 바깥 가장자리가 경계를 넘지 않게
		for r in runs:
			_ribbon(bp, bc, bu, bi, pts, r[0], r[1], bw, seal, s, seed, shift)
	for r in runs:
		_ribbon(bp, bc, bu, bi, pts, r[0], r[1], w, col, s, seed, ins)
	if tier > 0:  # 주인 테: 먹 획 바로 바깥 등급 색 붓 띠, 한지 밑획 위에 (밑획에 묻히던 것, 12-10 gif) (끊김 없이, 같은 묶음 = 그리기 호출 그대로)
		var rim_w := s.owner_rim_width * (s.elite_rim_width_mult if tier == 1 else 1.0)
		var edge := -_inward(pts) * ((w0 + extra) * 0.5 + rim_w + s.owner_edge_width * 0.5)  # 바깥 먹 선: 밝은 바닥·효과 위에서도 테가 뜨게
		_ribbon(bp, bc, bu, bi, pts, 0, pts.size() - 1, s.owner_edge_width, Color(Ink.INK, s.owner_rim_alpha), s, seed + 11.0, edge, true)
		var out := -_inward(pts) * ((w0 + extra) * 0.5 + rim_w * 0.5)  # 한지 밑획 바깥 가장자리 (크림 밑획에 묻히지 않게)
		_ribbon(bp, bc, bu, bi, pts, 0, pts.size() - 1, rim_w, oc, s, seed + 9.0, out, true)
	# 판정 경계 속심: 매끈한 꺾은선 대신 끊김 없는 가는 붓 획 (같은 묶음 → 그리기 호출 하나 줄어듦, 2026-12-03 그림 검사 '매끈한 원')
	var core := Color(Ink.PAPER, s.dark_core_alpha if dark else s.core_alpha)
	_ribbon(bp, bc, bu, bi, pts, 0, pts.size() - 1, (s.dark_core_width if dark else s.core_width) * CORE_BRUSH_K, core, s, seed + 5.0,
		0.0, true)
	return [bi, bp, bc, bu]


## 속심 붓 획 굵기 = core_width × 이 값 (붓 그림은 가장자리가 옅어 예전 선과 같은 굵기로 보이려면 더 넓게).
const CORE_BRUSH_K := 2.0
## 속심 마른 붓: 가장 옅은 곳의 진하기 몫 (1이면 예전처럼 고르다).
const CORE_DRY_MIN := 0.3


## 붓 굵기 출렁임의 가장 큰 반폭 비율 (_ribbon: (1 − j/2 + j) / 2, brush_jitter 1 기준 0.75).
const BAND_HALF_MAX := 0.75


## 닫힌 경계 점에서 _ribbon의 수직(d.orthogonal())이 모양 안쪽을 가리키면 +1, 바깥이면 −1 (감긴 방향, 넓이 부호).
## 가운데 점 대신 넓이 부호를 쓴다: 307°를 넘는 넓은 부채는 점들의 가운데가 빈 쐐기 쪽(모양 밖)으로 가기 때문 (검토).
## 수학 방향(반시계)으로 감기면 넓이 > 0이고 그때 orthogonal()(= (y, −x))은 바깥을 가리킨다.
static func _inward(pts: PackedVector2Array) -> float:
	var area := 0.0
	for i in pts.size() - 1:
		area += pts[i].x * pts[i + 1].y - pts[i + 1].x * pts[i].y
	return -1.0 if area > 0.0 else 1.0


## 붓 테 묶음 비우기 (그림새 값을 바꾼 뒤 — 캡처 도구·편집기).
static func clear_cache() -> void:
	_cache.clear()


## 낙관 점: 기본은 치기 직전에만 (stamp_idle 0). 찍힐 때 짙고 조금 크게.
static func _stamp(c: CanvasItem, at: Vector2, s: TelegraphStyleData, k: float, flash: bool) -> void:
	var alpha := s.stamp_flash_alpha if flash else s.stamp_idle * clampf(k * 1.5, 0.0, 1.0)
	if alpha <= 0.01:
		return
	var px := s.stamp_px * (s.stamp_flash_scale if flash else 1.0)
	c.draw_set_transform(at, 0.18, Vector2.ONE)
	Ink.blob(c, Vector2.ZERO, px * 0.62, Color(s.seal_dull, alpha), 3.0, 0.14)  # 붓으로 찍은 낙관 (같은 인주색)
	Ink.stroke(c, Vector2(-px * 0.28, 0.0), Vector2(px * 0.28, 0.0), px * 0.2, Color(Ink.PAPER, alpha * 0.55))  # 도장 안 글자 자리
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓 한 획: pts[i0..i1]을 따라 이어진 띠 (굵기는 획을 따라 출렁, 양 끝은 가늘게), 붓 획 그림(InkPaint.EDGE)을 길이로 늘여 입힌다.
## 그리지 않고 묶음(bp 점·bc 색·bu 그림 좌표·bi 삼각형 번호)에 보탠다: 마디마다 왼쪽·오른쪽 점 둘, 이웃 마디와 사각형 = 삼각형 둘.
static func _ribbon(bp: PackedVector2Array, bc: PackedColorArray, bu: PackedVector2Array, bi: PackedInt32Array,
		pts: PackedVector2Array, i0: int, i1: int, w: float, col: Color, s: TelegraphStyleData, seed: float, shift: float = 0.0,
		core := false) -> void:
	var n := i1 - i0 + 1
	if n < 2:
		return
	var base := bp.size()
	for j in n:
		var i := i0 + j
		var d := (pts[mini(i + 1, i1)] - pts[maxi(i - 1, i0)]).normalized()
		var nrm := d.orthogonal()
		var t := float(j) / float(n - 1)
		var taper := 1.0 if core else minf(1.0, minf(t, 1.0 - t) * 4.0 + 0.25)  # 붓을 대고 떼는 끝 (속심은 끊김 없이 고르게)
		var th := w * taper * (1.0 - s.brush_jitter * 0.5 + s.brush_jitter * _wave(i, seed, 0.5)) * 0.5
		var mid := pts[i] + nrm * shift  # shift: 띠 가운데를 점에서 수직으로 민 거리 (+ = nrm 쪽)
		bp.append(mid + nrm * th)
		bp.append(mid - nrm * th)
		var cc := col
		if core:  # 마른 붓: 끊김 없이 이어지되 진하기가 들쭉날쭉 (고른 가는 선이 '매끈한 흰 타원'으로 보여, 그림 검사 12-07)
			cc.a *= clampf(lerpf(CORE_DRY_MIN, 1.0, _wave(i, seed + 11.0, 0.47) * _wave(i, seed + 3.0, 0.19) * 2.4), CORE_DRY_MIN, 1.0)  # 설정 진하기를 넘지 않음
		bc.append(cc)
		bc.append(cc)
		var u := 0.3 + 0.3 * _wave(i, seed, 0.21) if core else t  # 속심: 그림 가운데 진한 결만 오가게 (끝 열은 거의 비어 이음매에서 사라짐, 검토)
		bu.append(Vector2(u, 0.0))
		bu.append(Vector2(u, 1.0))
		if j > 0:
			var q := base + (j - 1) * 2  # 앞 마디 왼쪽·오른쪽 = q, q+1 / 이 마디 = q+2, q+3
			bi.append_array(PackedInt32Array([q, q + 2, q + 3, q, q + 3, q + 1]))


## 0~1 부드러운 출렁임 (획을 따라 이웃 토막끼리 이어지게).
static func _wave(i: int, seed: float, freq: float) -> float:
	var x := float(i) * freq + seed
	return clampf(0.5 + 0.32 * sin(x) + 0.18 * sin(x * 2.3 + 1.7), 0.0, 1.0)


static func _hash(i: int, seed: float) -> float:
	var x := sin(float(i) * 12.9898 + seed * 78.233) * 43758.5453
	return x - floorf(x)


static func _now_fill(s: TelegraphStyleData, k: float, flash: bool) -> Color:
	return Color(s.seal_bright, (0.12 + 0.3 * k) + (0.2 if flash else 0.0))


static func _now_edge(s: TelegraphStyleData, flash: bool) -> Color:
	return Color(s.seal_bright.lightened(0.45), 1.0) if flash else Color(s.seal_bright, 0.85)


## 번짐 결 그림 좌표: 다각형 상자 안 자리를 먹 번짐 사각 그림의 가운데(GRAIN_UV)에 맞춘다 (모양은 그대로, 결만).
static func _grain_uvs(pts: PackedVector2Array) -> PackedVector2Array:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var size := Vector2(maxf(box.size.x, 1.0), maxf(box.size.y, 1.0))
	var uvs := PackedVector2Array()
	uvs.resize(pts.size())
	for i in pts.size():
		uvs[i] = GRAIN_UV.position + (pts[i] - box.position) / size * GRAIN_UV.size
	return uvs
