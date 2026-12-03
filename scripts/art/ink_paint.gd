class_name InkPaint
extends RefCounted
## 전투 화면의 단순 도형을 대신하는 먹·붓 그림 그리기 (그림 한 장씩 재사용: assets/vfx/ink_*.png, tools/art/bake_ink_ui.py).
## 매 프레임 많이 불려도 새 배열을 만들지 않는다 (텍스처 사각형 호출만).

const BAR_BACK := preload("res://assets/vfx/ink_bar_back.png")
const BAR_FILL := preload("res://assets/vfx/ink_bar_fill.png")
const WASH := preload("res://assets/vfx/ink_wash.png")
const WASH_RECT := preload("res://assets/vfx/ink_wash_rect.png")
const RING := preload("res://assets/vfx/ink_ring.png")
const ARROW := preload("res://assets/vfx/ink_arrow.png")
const TAIL := preload("res://assets/vfx/ink_tail.png")
const STREAK := preload("res://assets/vfx/ink_streak.png")
const WAVE := preload("res://assets/vfx/ink_wave.png")
const EDGE := preload("res://assets/vfx/ink_edge.png")
const STROKE := preload("res://assets/vfx/brush_line.png")  # 곧은 한 획: 왼쪽이 갈라진 털, 오른쪽이 뾰족한 붓끝 (2026-12-03 Codex 2차)
const SPLAT := preload("res://assets/vfx/brush_splat.png")
const CRESCENT := preload("res://assets/vfx/brush_crescent.png")  # 오른쪽으로 부푼 초승달 + 왼쪽 물보라
const BRUSH_RING := preload("res://assets/vfx/brush_ring.png")
const DOT := preload("res://assets/vfx/brush_dot.png")  # 먹 방울 하나 (맞음 심·방울·튐, 원 대신)
const BOLT := preload("res://assets/vfx/brush_bolt.png")  # 붓 번개 마디 (왼→오른, 양끝이 가운데 높이)
const RING_SMALL := preload("res://assets/vfx/brush_ring_small.png")  # 작게(~60px) 그려도 붓으로 읽히는 굵은 원상 (맞음 고리)
const ARROW_HEAD := preload("res://assets/vfx/brush_arrow.png")  # 두 획 붓 화살촉 (오른쪽이 끝)
const UNDER_GROW := 2.5  # bar 밑칠이 막대 양옆으로 나가는 폭 = pad × 이 값 (그림 전체에서 가장 멀리 나간다)


## 붓으로 그은 막대: 옅은 먹 획 바탕 위에 붉은 획이 왼쪽에서 찬다. 획 그림 한 장을 찬 만큼 가로로 늘여 쓴다
## (시작은 굵고 둥글고 끝은 가늘게 빠지는 한 획이라, 얼마를 채우든 끝이 붓끝으로 맺힌다).
static func bar(c: CanvasItem, rect: Rect2, ratio: float, fill: Color, back: Color = Color(1, 1, 1, 0.55),
		pad: float = 3.0, under: Color = Color(0, 0, 0, 0)) -> void:
	if under.a > 0.0:  # 어두운 바닥에서도 빈 자리가 보이게 옅은 한지색 밑칠 (먹 번짐 사각 판)
		wash_rect(c, rect.grow_individual(pad * UNDER_GROW, pad * 1.6, pad * UNDER_GROW, pad * 1.6), under)
	c.draw_texture_rect(BAR_BACK, rect.grow_individual(pad * 2.0, pad, pad * 2.0, pad), false, back)
	fill_part(c, rect, ratio, fill)


## 막대 자리 rect에 획 하나를 ratio만큼 (자국·겹쳐 그리기용).
static func fill_part(c: CanvasItem, rect: Rect2, ratio: float, fill: Color) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	if ratio <= 0.0:
		return
	c.draw_texture_rect(BAR_FILL, Rect2(rect.position, Vector2(maxf(rect.size.x * ratio, rect.size.y * 0.8), rect.size.y)), false, fill)


## 예고 줄 가장자리: 거친 붓 획 한 줄 (x0~x1, y가 줄 가운데, 두께 thick).
static func edge(c: CanvasItem, x0: float, x1: float, y: float, thick: float, color: Color) -> void:
	c.draw_texture_rect(EDGE, Rect2(x0, y - thick * 0.5, x1 - x0, thick), false, color)


## 붓으로 그은 고리: 바깥 가장자리가 반지름 radius에 닿는다.
static func ring(c: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	c.draw_texture_rect(RING, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## 먹 번짐 원판 (반지름 radius 안).
static func wash(c: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	c.draw_texture_rect(WASH, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## 먹 번짐 사각 판 (rect 안).
static func wash_rect(c: CanvasItem, rect: Rect2, color: Color) -> void:
	c.draw_texture_rect(WASH_RECT, rect, false, color)


## 먹 꼬리 획: from에서 시작해 dir 방향으로 length만큼 가늘게 빠진다 (굵은 쪽이 from).
static func tail(c: CanvasItem, from: Vector2, dir: Vector2, length: float, thick: float, color: Color) -> void:
	c.draw_set_transform(from, dir.angle(), Vector2.ONE)
	c.draw_texture_rect(TAIL, Rect2(0.0, -thick * 0.5, length, thick), false, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓으로 그은 호: center 둘레 반지름 radius, a0→a1(라디안). 굵은 획이 이어 붙어 끝으로 갈수록 가늘다 (thick = 시작 굵기).
static func arc(c: CanvasItem, center: Vector2, radius: float, a0: float, a1: float, thick: float, color: Color,
		segs: int = 16) -> void:
	var step := (a1 - a0) / segs
	for s in segs:
		var aa := a0 + step * s
		var th := thick * (1.0 - 0.55 * float(s) / segs)
		c.draw_set_transform(center + Vector2.from_angle(aa) * radius, aa + PI * 0.5 * signf(step), Vector2.ONE)
		c.draw_texture_rect(EDGE, Rect2(0.0, -th * 0.5, absf(step) * radius * 1.3, th), false, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓 그림 한 장을 a→b로 늘여 (두께 thick). 기본 도형(곧은 선·네모) 대신 (2026-11-20 규칙, 12-02 훑기).
## over: 양 끝으로 더 늘이는 몫 (꺾은 길 이음매가 끊겨 보이지 않게).
static func along(c: CanvasItem, tex: Texture2D, a: Vector2, b: Vector2, thick: float, color: Color, over: float = 0.0) -> void:
	var d := b - a
	var dl := d.length()
	if dl < 0.5 or color.a <= 0.0:
		return
	c.draw_set_transform(a, d.angle(), Vector2.ONE)
	c.draw_texture_rect(tex, Rect2(-dl * over, -thick * 0.5, dl * (1.0 + over * 2.0), thick), false, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 꺾은 길 pts를 마디마다 붓 그림으로.
static func path(c: CanvasItem, tex: Texture2D, pts: PackedVector2Array, thick: float, color: Color) -> void:
	for i in range(1, pts.size()):
		along(c, tex, pts[i - 1], pts[i], thick, color, 0.12)


## 붓 그림 한 장을 at에 ang만큼 돌려 (가로 size.x, 세로 size.y, 가운데 기준).
static func stamp(c: CanvasItem, tex: Texture2D, at: Vector2, ang: float, size: Vector2, color: Color) -> void:
	if color.a <= 0.0:
		return
	c.draw_set_transform(at, ang, Vector2.ONE)
	c.draw_texture_rect(tex, Rect2(-size * 0.5, size), false, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
