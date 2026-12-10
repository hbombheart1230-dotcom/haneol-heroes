class_name SteppedText
extends RefCounted
## 크기가 프레임마다 바뀌는 글자(튀어나오는 '광폭', 경복궁 구역 넘기 가림 글자)를 STEP px 단위 크기로 그리고 모자란 만큼 줄여 그린다.
## 글꼴은 크기(와 테두리 두께)마다 글자 그림을 새로 만든다 (폰에서는 글자판 텍스처를 다시 올리기까지). 매 프레임 새 크기면
## 매 프레임 그 비용이 든다 (PC 디버그: 구역 가림 1.1ms/틀 → 같은 크기 두 번째 0.16, '광폭' 0.76 → 0.02; build/plan 노트 stutter_ongoing_12-04).
## 단위로 올린 크기에서 줄이므로 줄이는 비율은 1 − (STEP−1)/크기 이상(104px면 0.93 이상), 단위에 맞는 크기는 전과 같은 그림이다.
## 크기를 재는 것(get_string_size)도 그 크기의 글자 그림을 만들므로 단위 크기에서 잰다.

const STEP := 8


## px 이상인 가장 작은 STEP 배수.
static func base_px(px: int) -> int:
	return maxi(ceili(float(px) / STEP) * STEP, STEP)


## UiStyle.text와 같다 (테두리 두께는 단위 크기에 그대로 → 줄인 만큼 얇아짐, 7% 안쪽).
static func text(c: CanvasItem, font: Font, pos: Vector2, s: String, px: int, col: Color, width: float = -1.0,
		outline: Color = Color(0, 0, 0, 0.75), outline_px: int = 6) -> void:
	var base := base_px(px)
	if base == px:
		UiStyle.text(c, font, pos, s, px, col, width, outline, outline_px)
		return
	var k := float(px) / base
	c.draw_set_transform(pos, 0.0, Vector2(k, k))
	UiStyle.text(c, font, Vector2.ZERO, s, base, col, width / k if width >= 0.0 else -1.0, outline, outline_px)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## 테두리 없는 왼쪽 정렬 글자 (CanvasItem.draw_string와 같다).
static func string(c: CanvasItem, font: Font, pos: Vector2, s: String, px: int, col: Color) -> void:
	s = Loc.t(s)
	var base := base_px(px)
	if base == px:
		c.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
		return
	var k := float(px) / base
	c.draw_set_transform(pos, 0.0, Vector2(k, k))
	c.draw_string(font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, base, col)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## 글자 폭 (단위 크기에서 재서 줄인 비율을 곱함).
static func width(font: Font, s: String, px: int) -> float:
	s = Loc.t(s)
	var base := base_px(px)
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, base).x * float(px) / base
