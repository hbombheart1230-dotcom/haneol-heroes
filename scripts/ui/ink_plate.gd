class_name InkPlate
extends RefCounted
## 글 뒤에 까는 먹 번짐 한 겹: 폭은 글에 맞추고 글자 몸이 한가운데에 온다 (사용자 12-28 "카드섹션 정확히 맞춰").
## 네모 판이 아니라 둘레가 스며 사라진다. 그림 한 장(tools/art/bake_ink_bleed.py)을 양 끝·가운데 셋으로 나눠 늘인다 → 긴 글도 끝 모양이 안 늘어난다.

const BLEED := preload("res://assets/vfx/ink_bleed.png")
const CAP := 96.0  ## 그림에서 둥근 끝 하나의 너비 (px)
const GLYPH_MID := 0.305  ## 글자 몸의 가운데는 밑줄에서 글자 크기 × 이만큼 위 (덕온공주체)
const SIDE := 1.0  ## 글 양옆으로 나가는 몫 (글자 크기의)
const TALL := 2.5  ## 한 줄 번짐의 높이 (글자 크기의)
const ROW_SIDE := 0.75  ## 줄이 늘면 둥근 끝도 커지니 옆으로 더 나간다 (늘어난 줄 높이의 몫)
const ROW_TALL := 1.4  ## 줄이 늘 때 높이가 느는 몫: 첫 줄과 끝 줄이 옅은 둘레에 걸리지 않게
const INK := Color(0.02, 0.02, 0.04, 0.74)


## 순수: 가운데가 mid_x이고 첫 줄 밑줄이 base인 글(rows줄, 줄 사이 lead × px, 가장 긴 줄 너비 wide)의 번짐 자리.
static func around(mid_x: float, base: float, px: float, rows: int, wide: float, lead: float = 1.15) -> Rect2:
	var gap := lead * px * (rows - 1)
	var s := Vector2(wide + (px * SIDE + gap * ROW_SIDE) * 2.0, px * TALL + gap * ROW_TALL)
	return Rect2(Vector2(mid_x, base + gap * 0.5 - px * GLYPH_MID) - s * 0.5, s)


## 순수: 가장 긴 줄의 너비 (이미 옮긴 글).
static func wide_of(shown: String, px: int, font: Font = UiStyle.TITLE_FONT) -> float:
	var w := 0.0
	for line in shown.split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return w


static func paint(c: CanvasItem, r: Rect2, color: Color) -> void:
	var ts := BLEED.get_size()
	var cap := minf(r.size.y * CAP / ts.y, r.size.x * 0.5)
	c.draw_texture_rect_region(BLEED, Rect2(r.position, Vector2(cap, r.size.y)), Rect2(0, 0, CAP, ts.y), color)
	c.draw_texture_rect_region(BLEED, Rect2(r.position + Vector2(cap, 0), Vector2(r.size.x - cap * 2.0, r.size.y)), Rect2(CAP, 0, ts.x - CAP * 2.0, ts.y), color)
	c.draw_texture_rect_region(BLEED, Rect2(r.position + Vector2(r.size.x - cap, 0), Vector2(cap, r.size.y)), Rect2(ts.x - CAP, 0, CAP, ts.y), color)
