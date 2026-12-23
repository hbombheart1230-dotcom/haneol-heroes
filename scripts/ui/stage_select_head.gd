class_name StageSelectHead
extends RefCounted
## 전장 고르기 위쪽: 영웅 초상·이름·성장 한 줄 (원정 보기면 "다음 영웅의 전장" 단추), 아래 줄 왼쪽 "영웅 고르기" 단추.
## StageSelect에서 나눔 (400줄 규칙, 동작 같음). 초상 원 꼭짓점은 StageSelect가 한 번 만든 것을 쓴다 (_head_pts·_head_uvs).


static func draw(s: StageSelect) -> void:
	var h := s.view_hero if s.expedition else s.hero
	s.draw_circle(StageSelect.HEAD, StageSelect.HEAD_R + 8.0, UiStyle.LACQUER)
	if h.portrait:
		if s._head_pts.is_empty():
			build(s)
		s.draw_circle(StageSelect.HEAD, StageSelect.HEAD_R, h.body_color.darkened(0.55))
		s.draw_polygon(s._head_pts, PackedColorArray([Color.WHITE]), s._head_uvs, h.portrait)
	s.draw_arc(StageSelect.HEAD, StageSelect.HEAD_R + 8.0, 0.0, TAU, 48, UiStyle.GOLD, 2.5)
	UiStyle.text(s, UiStyle.TITLE_FONT, Vector2(184, 140), h.display_name, 58, UiStyle.GOLD, -1)
	if s.expedition:
		UiStyle.button(s, s.next_rect(), "▶ 다음 영웅의 전장", StageSelect.NEXT_PX, s.press_what() == -3)
	else:
		UiStyle.text(s, UiStyle.BODY_FONT, Vector2(188, 178), s.growth_line(), 22, Color(UiStyle.PAPER, 0.8), -1, Color(0, 0, 0, 0.6), 3)
	UiStyle.button(s, s.change_rect(), s.change_label(), StageSelect.CHANGE_PX)


static func build(s: StageSelect) -> void:
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40.0)
		s._head_pts.append(StageSelect.HEAD + d * StageSelect.HEAD_R)
		s._head_uvs.append(Vector2(0.5, 0.5) + d * 0.5)
