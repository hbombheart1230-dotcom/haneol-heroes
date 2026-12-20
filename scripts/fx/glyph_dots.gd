class_name GlyphDots
extends RefCounted
## 붓 글자 먹 방울 찍기 (정적 도움 함수만): GlyphWriter·GlyphInk 둘 다 여기를 부르고, 여기는 둘 어느 것도 부르지 않는다
## (12-17 Codex: GlyphInk ↔ GlyphWriter 전역 클래스 고리 — 20.2에서 폰만 깨진 꼴이라 끊는다).

## 글자 하나를 먹 방울로 (shown: 획순 앞쪽 몫만). under면 먹 밑칠 (크게, 띄엄띄엄).
static func letter(c: CanvasItem, ch: String, at: Vector2, size_px: float, shown: float, col: Color,
		d: GlyphWriteData, under: bool) -> int:
	if shown <= 0.0 or col.a <= 0.0:
		return 0
	var pts := JamoStrokes.dots(ch, d.spacing, d.press, d.taper)
	var n := ceili(pts.size() * shown)
	var base := d.thick * size_px * (d.under_k if under else 1.0)
	var step := maxi(d.under_step, 1) if under else 1
	var drawn := 0
	for j in range(0, n, step):
		var v := pts[j]
		var s := base * v.z
		c.draw_texture_rect(d.dot_tex, Rect2(at + Vector2(v.x, v.y) * size_px - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
		drawn += 1
	return drawn


## 빛남 번짐: 획을 따라 크고 옅은 방울 몇 개.
static func glow(c: CanvasItem, ch: String, at: Vector2, size_px: float, col: Color, d: GlyphWriteData) -> void:
	var pts := JamoStrokes.dots(ch, d.spacing, d.press, d.taper)
	var s := d.thick * size_px * d.glow_k
	for j in range(0, pts.size(), 4):
		var v := pts[j]
		c.draw_texture_rect(d.dot_tex, Rect2(at + Vector2(v.x, v.y) * size_px - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


## 한지 물칠: 획순 앞쪽 몫만, 크고 옅은 한지빛 방울 띄엄띄엄 (같은 먹 방울 그림 — 그리기 한 묶음 그대로).
static func wash(c: CanvasItem, ch: String, at: Vector2, size_px: float, shown: float, col: Color, d: GlyphWriteData) -> int:
	if shown <= 0.0 or col.a <= 0.0:
		return 0
	var pts := JamoStrokes.dots(ch, d.spacing, d.press, d.taper)
	var n := ceili(pts.size() * shown)
	var s := d.thick * size_px * d.wash_k
	var drawn := 0
	for j in range(0, n, maxi(d.wash_step, 1)):
		var v := pts[j]
		c.draw_texture_rect(d.dot_tex, Rect2(at + Vector2(v.x, v.y) * size_px - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
		drawn += 1
	return drawn
