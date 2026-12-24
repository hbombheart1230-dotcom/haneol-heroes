class_name StageSelectExpedition
extends RefCounted
## 전장 고르기 아래 줄 가운데 "원정" 단추 그리기 (StageSelect에서 나눔, 400줄 규칙).


static func draw(s: StageSelect) -> void:
	if s.expedition:
		return
	var r := s.expedition_rect()
	var open := s.progress.expedition_open(s.hero) and not s.others.is_empty()
	UiStyle.press_panel(s, r, s.press_what() == -2, UiStyle.GOLD if open else UiStyle.GOLD_DIM)
	UiStyle.text(s, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + 38), "원정", 34,
		UiStyle.GOLD if open else UiStyle.GOLD_DIM, r.size.x)
	var sub := Loc.t("다른 영웅의 전장으로" if open else s.locked_line())  # 여러 줄 그리기는 UiStyle을 안 거친다
	var col := Color(UiStyle.PAPER, 0.85 if open else 0.55)
	s.draw_multiline_string_outline(UiStyle.BODY_FONT, Vector2(r.position.x + 8.0, r.position.y + 60), sub,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, StageSelect.SUB_PX, 2, 3, Color(0, 0, 0, 0.6))
	s.draw_multiline_string(UiStyle.BODY_FONT, Vector2(r.position.x + 8.0, r.position.y + 60), sub,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, StageSelect.SUB_PX, 2, col)
	if UiProbe.on:
		var lines := UpgradeCards.wrap_lines(UiStyle.BODY_FONT, sub, StageSelect.SUB_PX, r.size.x - 16.0, 9)
		for i in lines.size():
			UiProbe.text(s, UiStyle.BODY_FONT, Vector2(r.position.x + 8.0, r.position.y + 60 + i * StageSelect.SUB_PX), lines[i], StageSelect.SUB_PX, r.size.x - 16.0)
