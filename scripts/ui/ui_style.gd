class_name UiStyle
extends RefCounted
## 화면 꾸밈 공통 (하데스 참고 → 한국풍): 궁체(덕온공주체) 글자, 옻칠 판 + 금박 테두리.
## 화면 글자는 모두 한글로 쓴다 (영문 표기 없음). 영어를 고르면 그리는 이 길목에서 옮긴다 (Loc.t, 한국어면 그대로).
## 글꼴: 국립한글박물관 덕온공주체 (공공누리 제3유형: 출처 표시, 변경 금지 → 원본 파일 그대로 넣는다, 글자 줄이기 금지).
## 제목·본문을 한 글꼴로 쓰지만, 나중에 나눌 수 있게 이름은 둘로 둔다.

const TITLE_FONT := preload("res://assets/fonts/DeogonPrincess.ttf")
const BODY_FONT := TITLE_FONT
## 출처 표시는 "만든 이들" 화면 (CreditsScreen, data/credits/credits.tres).

const LACQUER := Color(0.08, 0.06, 0.06, 0.92)
const GOLD := Color(0.86, 0.68, 0.32)
const GOLD_DIM := Color(0.62, 0.48, 0.24)
const PAPER := Color(0.95, 0.91, 0.82)
const INK := Color(0.09, 0.09, 0.11)
## 켬·고른 값 (설정 줄): 한지 바탕 + 청자빛 테두리, 먹 글씨 — 빨강은 적 예고 몫이라 켬에 안 쓴다 (12-16).
const HANJI_ON := Color(0.88, 0.83, 0.70, 0.95)
const CELADON := Color(0.36, 0.58, 0.52)
## 묻는 상자 바탕 (나가기 확인 등): 먹빛, 청자 테두리와 함께.
const INK_PANEL := Color(0.07, 0.08, 0.09, 0.97)
## 글·그림이 많은 큰 칸(영웅·전장·원정·난이도·이니셜)을 누르는 동안: 청자 빛이 밴 먹 바탕 (글이 그대로 읽히게 한지 대신).
const PRESS_INK := Color(0.11, 0.19, 0.18, 0.95)
## 전투 화면의 도장 바탕·맞음 번쩍: 먹빛 (붉은 인주 SEAL은 적 위험·전투 밖 낙관만, 2026-12-03).
const SEAL_INK := Color(0.14, 0.11, 0.09)
const SEAL := Color(0.75, 0.14, 0.1)

## 글자 단계 (12-29 가독성 훑기). 가장 좁은 폰은 720 폭 = 360dp라 1dp = 2px. 새 글은 이 단계에서 고른다.
const HEAD_PX := 36  # 이름·제목은 이보다 크게 (18dp)
const BODY_PX := 28  # 읽어야 뜻을 아는 글: 풀이·안내·까닭 (14dp)
const NOTE_PX := 24  # 덧글·이름표·숫자 (12dp)
const BUTTON_PX := 33  # button()에 넘기는 값: 그려지는 글자는 0.85배 = BODY_PX


## 화면을 가득 채워 따라가게 (_ready에서 부름). 트리 안에서 앵커만 바꾸면 지금 크기(0)가 남아, 판 중에 화면 크기가 바뀌면
## (폴드 접고 펴기) 크기가 '새 폭 - 옛 폭'이 되어 단추가 화면 밖으로 나갔다 (12-24 메뉴 훑기). 시험이 크기를 미리 정했으면 그대로 둔다.
static func fill(c: Control) -> void:
	if c.size.x > 0.0:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 옻칠 판: 어두운 바탕 + 금박 겹테두리 + 네 모서리 장식.
static func panel(c: CanvasItem, r: Rect2, fill: Color = LACQUER, border: Color = GOLD) -> void:
	if UiProbe.on:
		UiProbe.box(c, r)
	c.draw_rect(r, fill)
	c.draw_rect(r, border, false, 3.0)
	c.draw_rect(r.grow(-7.0), Color(border, 0.45), false, 1.5)
	var k := minf(22.0, minf(r.size.x, r.size.y) * 0.2)
	for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if corner.x == r.position.x else -1.0
		var sy := 1.0 if corner.y == r.position.y else -1.0
		c.draw_line(corner + Vector2(sx * 4, sy * k), corner + Vector2(sx * 4, sy * 4), border, 3.0)
		c.draw_line(corner + Vector2(sx * 4, sy * 4), corner + Vector2(sx * k, sy * 4), border, 3.0)
		c.draw_circle(corner + Vector2(sx * 10, sy * 10), 2.5, border)


## 금박 단추. pressed면 한지·청자 켬 모양 (빨강은 적 예고 몫, 12-16). 단추 글자는 훈민정음풍 본문 글꼴 (사용자 결정, 제목만 붓글씨).
static func button(c: CanvasItem, r: Rect2, label: String, px: int = 38, pressed: bool = false) -> void:
	if UiProbe.on:
		UiProbe.box(c, r, "button")
	state_panel(c, r, pressed, GOLD)
	var size := int(px * 0.85)
	state_text(c, r.position + Vector2(0, r.size.y * 0.5 + size * 0.36), label, size, pressed, GOLD, r.size.x)


## 켬·고름·누름 판: 켜지면 한지 바탕 + 청자 테두리, 아니면 옻칠 + off_border. 모든 메뉴가 같은 말씨로 (빨강·금 없음).
static func state_panel(c: CanvasItem, r: Rect2, on: bool, off_border: Color = GOLD_DIM) -> void:
	panel(c, r, HANJI_ON if on else LACQUER, CELADON if on else off_border)


## 큰 칸 누름: 누르는 동안 청자 먹 바탕 + 청자 테두리, 아니면 옻칠 + off_border (빨강·금 없음).
static func press_panel(c: CanvasItem, r: Rect2, pressed: bool, off_border: Color = GOLD_DIM) -> void:
	panel(c, r, PRESS_INK if pressed else LACQUER, CELADON if pressed else off_border)


## 그 판 위 글: 켜지면 먹 글씨(밝은 얇은 테), 아니면 off 색.
static func state_text(c: CanvasItem, pos: Vector2, s: String, px: int, on: bool, off: Color, width: float = -1.0,
		font: Font = BODY_FONT) -> void:
	if on:
		text(c, font, pos, s, px, INK, width, Color(PAPER, 0.5), 3)
	else:
		text(c, font, pos, s, px, off, width)


## 테두리 있는 글자 (가운데 정렬 기본). width < 0이면 왼쪽 정렬.
static func text(c: CanvasItem, font: Font, pos: Vector2, s: String, px: int, col: Color, width: float = -1.0,
		outline: Color = Color(0, 0, 0, 0.75), outline_px: int = 6) -> void:
	s = Loc.t(s)
	if UiProbe.on:
		UiProbe.text(c, font, pos, s, px, width, col.a, col)
	var align := HORIZONTAL_ALIGNMENT_LEFT if width < 0.0 else HORIZONTAL_ALIGNMENT_CENTER
	if outline_px > 0:
		c.draw_string_outline(font, pos, s, align, width, px, outline_px, Color(outline, outline.a * col.a))
	c.draw_string(font, pos, s, align, width, px, col)


## 영어 글이 width를 넘으면 넘지 않을 때까지 글자를 줄인 크기 (한국어는 늘 px 그대로 — 한국어 화면은 바꾸지 않는다).
static func fit_px(font: Font, s: String, px: int, width: float, min_px: int = NOTE_PX) -> int:
	if not Loc.english or width <= 0.0:
		return px
	s = Loc.t(s)
	while px > min_px and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


## 언어와 상관없이 width에 들게 줄인 크기 (덧글 크기까지만).
static func shrink_px(font: Font, s: String, px: int, width: float, min_px: int = NOTE_PX) -> int:
	s = Loc.t(s)
	while px > min_px and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


## 붓으로 그은 가로 금선 (제목 아래 장식).
static func gold_rule(c: CanvasItem, center: Vector2, half_width: float, a: float = 1.0) -> void:
	c.draw_line(center - Vector2(half_width, 0), center + Vector2(half_width, 0), Color(GOLD, 0.8 * a), 2.0)
	c.draw_circle(center, 4.0, Color(GOLD, a))
