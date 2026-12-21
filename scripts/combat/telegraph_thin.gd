class_name TelegraphThin
extends RefCounted
## 겹친 졸병 띠 중 뒤에 칠 것의 테 (TelegraphOverlap): 가는 붉은 선 하나가 '붓 없는 맨 도형'으로 보였다 (사용자 12-22) →
## 큰 테와 같은 먹 붓 토막 세 겹 (한지 밑획 + 안쪽 인주 + 먹 획)을 작게. 끊김은 큰 테처럼 군데군데.
## 출렁임·붓 굵기 모두 판정 안쪽으로만: 바깥 가장자리가 판정 경계를 넘지 않는다 (큰 테는 경계 위 ±BAND_WOBBLE).
## 그리기 호출: 띠 하나에 묶음 하나 (예전 가는 테와 같음). 판정·예고 시간·채움 없음은 그대로, 그림만.

## 세 겹 굵기 (brush_width × thin_width 기준): 한지 밑획은 이만큼 더 넓게, 인주는 이 몫.
const UNDER_K := 1.7
const SEAL_K := 0.7


## 띠 테 점: 길이 a·반폭 b의 네모를 촘촘히, 모서리 빼고 안쪽으로만 출렁 (0 ~ min(BAND_WOBBLE, 반폭×0.12)px).
static func band_pts(a: float, b: float, step: float) -> PackedVector2Array:
	var base := TelegraphGeom.dense(PackedVector2Array([Vector2(0, b), Vector2(a, b), Vector2(a, -b), Vector2(0, -b), Vector2(0, b)]), step * 0.75)
	var amp := minf(TelegraphPaint.BAND_WOBBLE, b * 0.12)
	var out := PackedVector2Array()
	for i in base.size():
		var p := base[i]
		var corner := (is_equal_approx(p.x, 0.0) or is_equal_approx(p.x, a)) and is_equal_approx(absf(p.y), b)
		if not corner:
			var w := TelegraphPaint._wave(i, b + 3.0, 1.35) * amp  # 0 ~ amp, 늘 안쪽으로
			if is_equal_approx(absf(p.y), b):  # 긴 두 변: 가운데 줄 쪽으로
				p.y -= signf(p.y) * w
			elif is_equal_approx(p.x, 0.0):  # 뒤 끝: 앞으로
				p.x += w
			else:  # 앞 끝: 뒤로
				p.x -= w
		out.append(p)
	return out


## 묶음 [삼각형 번호, 점, 색, 그림 좌표]. 넣은 차례 = 그리는 차례: 한지 밑획 → 인주 → 먹 획.
static func build(pts: PackedVector2Array, s: TelegraphStyleData, seed: float) -> Array:
	var bp := PackedVector2Array()
	var bc := PackedColorArray()
	var bu := PackedVector2Array()
	var bi := PackedInt32Array()
	var w := s.brush_width * s.thin_width
	var inward := TelegraphPaint._inward(pts)
	var layers := [  # [굵기, 색]
		[w * UNDER_K, Color(Ink.PAPER, maxf(s.under_alpha, s.halo_alpha * 0.6))],
		[w * SEAL_K, Color(s.seal_bright, s.seal_band_alpha * s.thin_alpha)],
		[w, Color(s.ink_color.lerp(s.seal_dull, s.rim_tint), s.brush_alpha * s.thin_alpha)],
	]
	var runs := _runs(pts, s, seed)
	for l: Array in layers:
		var lw: float = l[0]
		var shift := inward * lw * TelegraphPaint.BAND_HALF_MAX  # 획 바깥 가장자리 = 판정 경계 (안쪽으로만)
		for r: Array in runs:
			TelegraphPaint._ribbon(bp, bc, bu, bi, pts, r[0], r[1], lw, l[1], s, seed, shift)
	return [bi, bp, bc, bu]


## 끊기지 않은 토막 [시작, 끝] (큰 테와 같은 끊김 자리).
static func _runs(pts: PackedVector2Array, s: TelegraphStyleData, seed: float) -> Array:
	var runs: Array = []
	var start := 0
	for i in pts.size():
		if i == pts.size() - 1 or TelegraphPaint._wave(i, seed + 31.0, 0.33) < s.gap_rate:
			if i > start:
				runs.append([start, i])
			start = i + 1
	return runs
