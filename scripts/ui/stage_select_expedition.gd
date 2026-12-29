class_name StageSelectExpedition
extends RefCounted
## 전장 고르기 아래 줄 가운데 "원정" 단추 그리기 (StageSelect에서 나눔, 400줄 규칙).


static func draw(s: StageSelect) -> void:
	if s.expedition:
		return
	var r := s.expedition_rect()
	var open := s.progress.expedition_open(s.hero) and not s.others.is_empty()
	UiStyle.press_panel(s, r, s.press_what() == -2, UiStyle.GOLD if open else UiStyle.GOLD_DIM)
	UiStyle.text(s, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + 36), "원정", UiStyle.HEAD_PX,
		UiStyle.GOLD if open else UiStyle.GOLD_DIM, r.size.x)
	var lines := UpgradeCards.wrap_lines(UiStyle.BODY_FONT, "다른 영웅의 전장으로" if open else s.locked_line(), StageSelect.SUB_PX, r.size.x - 16.0, 2)
	for i in lines.size():
		var y := 78.0 if lines.size() == 1 else 67.0 + i * 27.0
		UiStyle.text(s, UiStyle.BODY_FONT, Vector2(r.position.x + 8.0, r.position.y + y), lines[i], StageSelect.SUB_PX,
			Color(UiStyle.PAPER, 0.85 if open else 0.7), r.size.x - 16.0, Color(0, 0, 0, 0.6), 3)
