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


## 바닥 먹 자국 (그림자·풀숲 바탕 등): 납작한 먹 번짐 판 (가운데 center, 반지름 radius, 세로 squash).
## 단색 다각형 덩어리(Ink.blob) 대신 — 전투 화면 기본 도형 금지 (사용자 20.16 '전장 얼룩', 12-20).
## 번짐 그림은 가장자리가 옅게 빠져 예전 덩어리와 같은 크기로 보이게 STAIN_K를 곱한다.
const STAIN_K := 1.15
static func stain(c: CanvasItem, center: Vector2, radius: float, color: Color, squash: float = 1.0) -> void:
	c.draw_texture_rect(WASH, stain_rect(center, radius, squash), false, color)


static func stain_rect(center: Vector2, radius: float, squash: float = 1.0) -> Rect2:
	var h := Vector2(radius, radius * squash) * STAIN_K
	return Rect2(center - h, h * 2.0)


## 먹 번짐 사각 판 (rect 안).
static func wash_rect(c: CanvasItem, rect: Rect2, color: Color) -> void:
	c.draw_texture_rect(WASH_RECT, rect, false, color)


## 먹 꼬리 획: from에서 시작해 dir 방향으로 length만큼 가늘게 빠진다 (굵은 쪽이 from).
static func tail(c: CanvasItem, from: Vector2, dir: Vector2, length: float, thick: float, color: Color) -> void:
	c.draw_set_transform(from, dir.angle(), Vector2.ONE)
	c.draw_texture_rect(TAIL, Rect2(0.0, -thick * 0.5, length, thick), false, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓으로 그은 호: center 둘레 반지름 radius, a0→a1(라디안). 굵은 획이 이어 붙어 끝으로 갈수록 가늘다 (thick = 시작 굵기).
## squash = 세로로 눕힌 몫. 획마다 제 자리표를 놓으므로 부르는 쪽의 draw_set_transform은 남지 않는다: 자리와 납작함은 여기로 넘긴다.
static func arc(c: CanvasItem, center: Vector2, radius: float, a0: float, a1: float, thick: float, color: Color,
		segs: int = 16, squash: float = 1.0) -> void:
	var step := (a1 - a0) / segs
	for s in segs:
		var aa := a0 + step * s
		var th := thick * (1.0 - 0.55 * float(s) / segs)
		var p := arc_piece(center, radius, aa, signf(step), squash)
		c.draw_set_transform(Vector2(p.x, p.y), p.z, Vector2.ONE)
		c.draw_texture_rect(EDGE, Rect2(0.0, -th * 0.5, absf(step) * radius * 1.3 * p.w, th), false, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 호의 한 획 (순수): x·y = 시작 자리, z = 나아가는 각, w = 납작해진 만큼의 길이 몫.
static func arc_piece(center: Vector2, radius: float, a: float, turn: float, squash: float) -> Vector4:
	var flat := Vector2(1.0, squash)
	var at := center + Vector2.from_angle(a) * radius * flat
	var way := Vector2.from_angle(a + PI * 0.5 * turn) * flat
	return Vector4(at.x, at.y, way.angle(), way.length())


## 먹 방울을 겹쳐 찍은 호 (반격 남은 시간 등 UI 고리): 둥근 방울이라 돌림 없이 찍어 한 번에 묶여 그려지고 이음매가 없다.
## 시작 굵기 thick에서 끝으로 갈수록 가늘다. spacing = 방울 사이 / 굵기.
static func dot_arc(c: CanvasItem, center: Vector2, radius: float, a0: float, a1: float, thick: float, color: Color,
		spacing: float = 0.4) -> void:
	var n := maxi(2, ceili(absf(a1 - a0) * radius / maxf(thick * spacing, 1.0)))
	for i in n + 1:
		var t := float(i) / n
		var th := thick * (1.0 - 0.4 * t)
		var p := center + Vector2.from_angle(lerpf(a0, a1, t)) * radius
		c.draw_texture_rect(DOT, Rect2(p - Vector2(th, th) * 0.5, Vector2(th, th)), false, color)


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


## brush_fill 한 마디 가장 짧은 길이 (px).
const BRUSH_FILL_SEG_MIN := 140.0


## 붓 획을 겹쳐 칠한 판 (rect 안, 늘인 네모 그림 대신 — 2026-12-07 그림 검사 '빨간 가로 띠'): rows줄의 곧은 붓 획(STROKE)을
## 마디마다 방향을 바꿔 이어 칠한다 (가장자리는 털 갈라짐·붓끝, 겹친 곳은 짙게). 겹침을 생각해 한 획 진하기를 낮춘다.
## 같은 그림이라 그리기 호출은 묶음 하나. seed: 마디 위치·굵기 흔들림.
## at·ang: 판을 놓는 자리와 각도. 부르는 쪽이 draw_set_transform을 먼저 걸어도 획(along)마다 제 자리를 다시 정해 지워지므로 여기로 받는다 (32).
static func brush_fill(c: CanvasItem, rect: Rect2, color: Color, seed: float = 0.0, rows: int = 4, at := Vector2.ZERO, ang: float = 0.0) -> void:
	if color.a <= 0.0 or rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var col := Color(color, 1.0 - pow(1.0 - color.a, 0.4))  # 겹치는 곳은 짙게, 붓끝 쪽은 옅게 (평균은 원래 진하기 가까이)
	for s: Array in fill_strokes(rect, seed, rows, at, ang):
		along(c, STROKE, s[0], s[1], s[2], col)


## 순수: brush_fill이 긋는 획들 [처음, 끝, 굵기] (굵기까지 모두 rect 안, 그다음 ang만큼 돌려 at에 놓는다).
static func fill_strokes(rect: Rect2, seed: float, rows: int, at := Vector2.ZERO, ang: float = 0.0) -> Array[Array]:
	var out: Array[Array] = []
	rows = maxi(rows, 1)
	var rh := rect.size.y / rows * 2.4  # 한 줄 굵기 (붓 획 그림은 위아래가 옅어 이웃 줄과 넉넉히 겹친다)
	if rows == 1:
		rh = rect.size.y
	var seg := maxf(rect.size.y * 3.5, BRUSH_FILL_SEG_MIN)  # 번쩍이 얇아지며 사라질 때 마디 수가 치솟지 않게
	for i in rows:
		var y0 := rect.position.y + rh * 0.5 + (0.0 if rows == 1 else i * (rect.size.y - rh) / (rows - 1))
		var x := rect.position.x - seg * fposmod(0.37 * i + 0.21 * seed, 1.0) * 0.5
		var j := 0
		while x < rect.end.x:
			var x0 := maxf(x, rect.position.x)
			var x1 := minf(x + seg, rect.end.x)
			if x1 - x0 > 4.0:
				var th := rh * (0.85 + 0.3 * absf(sin(seed * 1.7 + i * 2.3 + j * 1.1)))
				th = minf(th, rect.size.y)
				var y := clampf(y0, rect.position.y + th * 0.5, rect.end.y - th * 0.5)
				var a := Vector2(x0, y)
				var b := Vector2(x1, y)
				if (i + j) % 2 == 1:  # 마디마다 붓 방향을 바꿔 털 끝·붓끝이 고루 섞이게
					var t := a
					a = b
					b = t
				out.append([at + a.rotated(ang), at + b.rotated(ang), th])
			x += seg * 0.5
			j += 1
	return out
