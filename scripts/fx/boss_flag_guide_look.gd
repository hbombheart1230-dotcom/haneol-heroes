class_name BossFlagGuideLook
extends RefCounted
## 멀리 군기 안내 겉 두 안 (BossFlagData.guide_style 1·2, 12-17 사용자 "잘 보이게 하는건 좋은데 너무 뜬다"): 세상에 스민 먹 붓으로.
## 1 마른 붓 먹실: 굵기가 흔들리며 끊기는 가는 먹 줄, 군기 쪽 짙고 와키 쪽 옅음 + 위에 더 가는 결 한 겹.
## 2 바람 자국: 군기에서 와키 쪽으로 흘러가는 짧은 먹 바람 획 몇 개 + 아주 옅은 실.
## 가장자리: 붓 두 획 꺾쇠 (먹, 한지빛 얇은 테), 2는 뒤에 바람 꼬리 둘. 군기 밑: 땅에 먹 번짐.


## 군기 → 우두머리 줄.
static func tether(c: CanvasItem, d: BossFlagData, a: Vector2, b: Vector2, t: float) -> void:
	var len := a.distance_to(b)
	if len < 1.0:
		return
	var dir := (b - a) / len
	if d.guide_style == 2:
		InkPaint.along(c, InkPaint.STROKE, a, b, 3.0, Color(d.guide_wind, d.guide_wind.a * 0.25))
		var n := 5
		for i in n:
			var u := fposmod(t * 0.35 + float(i) / float(n), 1.0)
			var fade := sin(u * PI)
			var p := a + dir * len * u
			InkPaint.along(c, InkPaint.TAIL, p - dir * 34.0, p + dir * 34.0, 9.0, Color(d.guide_wind, d.guide_wind.a * fade))
		return
	var seg := 64.0
	var s := 0.0
	var k := 0
	while s < len:
		var e := minf(s + seg * (0.75 + 0.25 * sin(float(k) * 2.3)), len)
		var u := s / len
		var w := 4.0 + 3.0 * absf(sin(float(k) * 1.7 + t * 0.8))
		var col := Color(d.guide_ink, d.guide_ink.a * lerpf(1.0, 0.18, u))
		InkPaint.along(c, InkPaint.STROKE, a + dir * s, a + dir * e, w, col)
		s = e + 10.0 + 6.0 * absf(sin(float(k) * 3.1))  # 마른 붓 끊김
		k += 1


## 화면 가장자리 꺾쇠 (at = 가장자리 점, ang = 군기 쪽).
static func pointer(c: CanvasItem, d: BossFlagData, at: Vector2, ang: float, pulse: float) -> void:
	var col := d.guide_wind if d.guide_style == 2 else d.guide_ink
	var dir := Vector2.from_angle(ang)
	var tip := at + dir * 10.0
	var arm := d.guide_arrow * 0.4 * (0.92 + 0.08 * pulse)  # Codex 12-17 "꺾쇠가 작아 방향이 약함" 30→40px
	for sgn in [1.0, -1.0]:
		var back := tip - dir.rotated(sgn * 0.55) * arm
		InkPaint.along(c, InkPaint.STROKE, back, tip, 11.0, Color(UiStyle.PAPER, 0.3 * pulse))  # 얇은 한지 테
		InkPaint.along(c, InkPaint.STROKE, back, tip, 7.0, Color(col, minf(col.a + 0.25, 0.95) * pulse))
	if d.guide_style == 2:
		for i in 2:
			var off := dir.orthogonal() * (float(i) * 2.0 - 1.0) * 9.0
			InkPaint.along(c, InkPaint.TAIL, tip - dir * 70.0 + off, tip - dir * 30.0 + off, 6.0, Color(col, col.a * 0.6 * pulse))


## 필살 답 창: 군기 둘레 숨쉬는 한지빛 붓 고리 (먹 그림자 위).
static func answer_mark(c: CanvasItem, d: BossFlagData, at: Vector2, t: float, pulse: float, near: bool = false) -> void:
	var r := d.answer_ring * (0.9 + 0.15 * pulse) * (d.answer_near_mult if near else 1.0)
	if near:  # 위에서 가리키는 붓 화살촉 (아래로, 출렁)
		var top := at + Vector2(0, -d.answer_near_lift - 10.0 * sin(t * TAU * 1.4))
		var sz := Vector2(d.answer_near_arrow, d.answer_near_arrow * 0.8)
		InkPaint.stamp(c, InkPaint.DOT, top, 0.0, Vector2.ONE * d.answer_near_arrow * 1.25, Color(d.guide_shadow, 0.75))
		InkPaint.stamp(c, InkPaint.ARROW_HEAD, top, PI * 0.5, sz * 1.2, d.guide_shadow)
		InkPaint.stamp(c, InkPaint.ARROW_HEAD, top, PI * 0.5, sz, d.answer_color)
	InkPaint.stamp(c, InkPaint.BRUSH_RING, at, t * 0.6, Vector2.ONE * r * 2.3, d.guide_shadow)
	InkPaint.stamp(c, InkPaint.BRUSH_RING, at, t * 0.6, Vector2.ONE * r * 2.0, Color(d.answer_color, d.answer_color.a * pulse))


## 필살 답 창: 화면 가장자리 굵은 한지빛 붓 화살촉 (먹 바탕).
static func answer_arrow(c: CanvasItem, d: BossFlagData, at: Vector2, ang: float, pulse: float) -> void:
	var sz := Vector2(d.answer_arrow, d.answer_arrow * 0.8) * (0.94 + 0.06 * pulse)
	InkPaint.stamp(c, InkPaint.DOT, at, 0.0, Vector2.ONE * d.answer_arrow * 1.25, Color(d.guide_shadow, 0.75))  # 먹 방울 바탕 (밝은·어두운 판 모두)
	InkPaint.stamp(c, InkPaint.ARROW_HEAD, at, ang, sz * 1.2, d.guide_shadow)
	InkPaint.stamp(c, InkPaint.ARROW_HEAD, at, ang, sz, d.answer_color)  # 두 획 화살 — 가늘어 52px는 안 보였음 (12-18 영상)


## 군기 밑 땅 먹 번짐.
static func ground(c: CanvasItem, d: BossFlagData, at: Vector2, pulse: float) -> void:
	var col := d.guide_wind if d.guide_style == 2 else d.guide_ink
	InkPaint.wash(c, at + Vector2(0, 10), d.guide_wash * (0.95 + 0.05 * pulse), Color(col, col.a * 0.45))
