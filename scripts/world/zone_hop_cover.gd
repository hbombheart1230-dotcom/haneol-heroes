class_name ZoneHopCover
extends RefCounted
## 구역 넘기는 동안 화면 가림 모양 (ZoneHopView.ScreenPart._draw가 부른다, 값은 ZoneHopFeel).
## 있는 먹 붓 그림 방식만: 붓 획은 폴리곤 쓸기(거친 가장자리·마른 붓 결), 글자는 폰트 그리기. 붉은 인주는 쓰지 않는다.


## c: 그리는 곳, r: 화면, k: 가림 0~1, dir: 넘어가는 쪽 (전장 = 화면 방향), t: 흐른 시간(초).
static func draw(c: CanvasItem, r: Rect2, k: float, dir: Vector2, f: ZoneHopFeel, t: float) -> void:
	if k <= 0.0 or f == null:
		return
	match f.cover_style:
		ZoneHopFeel.CoverStyle.BRUSH_WIPE:
			_wipe(c, r, k, dir, f)
		ZoneHopFeel.CoverStyle.GLYPHS:
			_glyphs(c, r, k, f, t)
		_:
			c.draw_rect(r, Color(f.cover_color, f.cover_color.a * k))


## 넘어가는 쪽으로 쓸고 지나가는 붓 한 획: 앞 가장자리는 거칠고, 마른 붓 결이 앞서 나간다.
static func _wipe(c: CanvasItem, r: Rect2, k: float, dir: Vector2, f: ZoneHopFeel) -> void:
	var d := dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	var side := d.orthogonal()
	var half := r.size.length() * 0.5
	var mid := r.get_center()
	var front := lerpf(-half - f.wipe_rough * 2.0, half + f.wipe_rough * 2.0, k)  # 가장자리가 놓인 자리 (d 방향 거리)
	var n := 28
	var pts := PackedVector2Array()
	pts.append(mid - d * (half * 2.0 + f.wipe_rough * 4.0) + side * half * 1.2)
	pts.append(mid - d * (half * 2.0 + f.wipe_rough * 4.0) - side * half * 1.2)
	for i in n + 1:
		var u := float(i) / n
		var s := lerpf(-1.0, 1.0, u) * half * 1.2
		pts.append(mid + d * (front + _rough(u, f)) + side * s)
	c.draw_colored_polygon(pts, f.cover_color)
	for j in f.wipe_streaks:  # 마른 붓 결: 가장자리 앞으로 삐져나온 가는 획
		var u2 := (float(j) + 0.5) / f.wipe_streaks
		var s2 := lerpf(-1.0, 1.0, u2) * half
		var len := f.wipe_rough * (1.2 + fposmod(float(j) * 0.37, 1.0))
		var a := mid + d * (front + _rough(u2, f)) + side * s2
		InkPaint.tail(c, a + d * len, -d, len, (5.0 + fposmod(float(j) * 1.7, 3.0)) * 1.9, Color(f.cover_edge_color, f.cover_edge_color.a * clampf(k * 2.0, 0.0, 1.0)))


static func _rough(u: float, f: ZoneHopFeel) -> float:
	return (sin(u * 31.0) * 0.5 + sin(u * 13.0 + 1.3) * 0.5) * f.wipe_rough


## 판 시작 예열(TextWarm)이 미리 그릴 글자 [글꼴, 글, px, 테두리 px]: 글자 가림(GLYPHS)인 전장이면 가림 글자를
## 가림이 차오르며 닿는 단위 크기(glyph_px × 0.6~1.2 → SteppedText 8px 단위)마다, 테두리 없이 (_glyphs와 같게).
## 구역을 넘는 그 틀에 크기 열 개를 한꺼번에 처음 그렸다 (PC 경복궁 97s, 끊김 12-05).
static func warm_texts(f: ZoneHopFeel) -> Array:
	var out: Array = []
	if f == null or f.cover_style != ZoneHopFeel.CoverStyle.GLYPHS or f.glyph_set.is_empty():
		return out
	var seen := {}
	for px in range(int(f.glyph_px * 0.6), int(f.glyph_px * 1.2) + 1):
		var b := SteppedText.base_px(px)
		if not seen.has(b):
			seen[b] = true
			out.append([UiStyle.TITLE_FONT, "".join(f.glyph_set), b, 0])
	return out


## 글자 봉인 풀림: 바탕이 어두워지며 글자가 사방에서 가운데로 모이고, 가림이 꽉 차면 환하게 풀린다 (k 1 근처 글자 크게).
static func _glyphs(c: CanvasItem, r: Rect2, k: float, f: ZoneHopFeel, t: float) -> void:
	c.draw_rect(r, Color(f.cover_color, f.cover_color.a * k))
	var mid := r.get_center()
	var n := f.glyph_set.size()
	var font := UiStyle.TITLE_FONT
	for i in n:
		var ang := TAU * float(i) / maxf(n, 1.0) + t * 0.6
		var far := r.size.length() * 0.45 * (1.0 - k) + 60.0
		var at := mid + Vector2.from_angle(ang) * far
		var px := int(f.glyph_px * (0.6 + 0.6 * k))
		var w := SteppedText.width(font, f.glyph_set[i], px)  # 크기가 매 틀 바뀌므로 8px 단위로 그리고 줄임 (SteppedText)
		SteppedText.string(c, font, at - Vector2(w * 0.5, -px * 0.35), f.glyph_set[i], px, Color(f.cover_edge_color, f.cover_edge_color.a * k))
