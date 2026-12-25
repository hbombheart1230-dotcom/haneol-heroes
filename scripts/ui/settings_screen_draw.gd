class_name SettingsScreenDraw
extends RefCounted
## 설정 화면 그리기 (SettingsScreen에서 나눔, 400줄 규칙). 줄·단추 자리와 값은 SettingsScreen이 안다.
## 켬·누름·확인 상자·밀대 손잡이는 먹·한지 + 청자 (빨강은 적 예고 몫, 12-16).


static func draw(s: SettingsScreen) -> void:
	if not s.visible:
		return
	s.draw_rect(Rect2(Vector2.ZERO, s._vp()), Color(0, 0, 0, 0.6))
	var p := s.panel_rect()
	UiStyle.panel(s, p, UiStyle.LACQUER, UiStyle.GOLD)
	UiStyle.text(s, UiStyle.TITLE_FONT, Vector2(p.position.x, p.position.y + 92), "설정", 72, UiStyle.GOLD, p.size.x)
	UiStyle.gold_rule(s, Vector2(p.get_center().x, p.position.y + 118), p.size.x * 0.3)
	for i in SettingsScreen.ROWS.size():
		var row := SettingsScreen.ROWS[i]
		var r := s.row_rect(i)
		var sense := SettingsScreen.SENSE_ROWS.has(row)
		var base := r.position.y + 34.0 if sense else r.get_center().y + 12.0
		UiStyle.text(s, UiStyle.BODY_FONT, Vector2(r.position.x, base), SettingsScreen.LABELS[row], 34, UiStyle.PAPER)
		if sense:
			SettingsSense.draw(s, r, int(s.value_of(row)))
		elif SettingsScreen.SLIDERS.has(row):
			_slider(s, s.slider_rect(i), float(s.value_of(row)))
		else:
			var on := bool(s.value_of(row)) or s.is_cycle(row)  # 언어는 켬/끔이 아니라 어느 값이든 밝게
			var t := s.toggle_rect(i)
			var word: String = s.cycle_word(row) if s.is_cycle(row) else ("켬" if on else "끔")
			UiStyle.state_panel(s, t, on)
			UiStyle.state_text(s, t.position + Vector2(0, t.size.y * 0.5 + 12.0), word, 32, on, Color(UiStyle.PAPER, 0.6), t.size.x)
	var rp := s.replay_rect()
	UiStyle.button(s, rp, "다시 보기", UiStyle.fit_px(UiStyle.BODY_FONT, "다시 보기", 26, rp.size.x - 16.0))
	UiStyle.button(s, s.close_rect(), "닫기", 40)
	UiStyle.button(s, s.exit_rect(), SettingsScreen.EXIT_TEXT.get(s.exit_mode, SettingsScreen.EXIT_TEXT[&"title"])[0], 40)  # 확인 중이어도 나가기 글 그대로
	UiStyle.button(s, s.credits_rect(), "만든 이들", 26)  # 출처 표시·저작권 고지
	if FrameLogShare.available():
		UiStyle.button(s, s.share_rect(), s._share_text, 20)
	if TestToggles.enabled():
		UiStyle.button(s, s.test_rect(), "시험", 20)
	if s.is_confirming():
		_confirm(s)


## 나가기 확인 상자: 먹 바탕 + 청자 테두리 (예전 붉은 판).
static func _confirm(s: SettingsScreen) -> void:
	s.draw_rect(s.panel_rect(), Color(0, 0, 0, 0.55))
	if UiProbe.on:
		UiProbe.veil(s)
	var b := s.confirm_rect()
	UiStyle.panel(s, b, UiStyle.INK_PANEL, UiStyle.CELADON)
	var lines := [s._exit_text(1), s._exit_text(2)].filter(func(l: String) -> bool: return l != "")
	var y0 := b.position.y + (80.0 if lines.size() > 1 else 100.0)
	for i in lines.size():
		UiStyle.text(s, UiStyle.BODY_FONT, Vector2(b.position.x, y0 + i * 48.0), lines[i], 38, UiStyle.PAPER, b.size.x)
	UiStyle.button(s, s.confirm_yes_rect(), s._exit_text(0), 38)
	UiStyle.button(s, s.confirm_no_rect(), "취소", 38)


## 밀대: 금빛 줄 그대로, 손잡이는 한지 + 청자 고리.
static func _slider(c: SettingsScreen, s: Rect2, v: float) -> void:
	var mid := s.position.y + s.size.y * 0.5
	c.draw_line(Vector2(s.position.x, mid), Vector2(s.end.x, mid), Color(UiStyle.GOLD_DIM, 0.7), 6.0)
	c.draw_line(Vector2(s.position.x, mid), Vector2(s.position.x + s.size.x * v, mid), UiStyle.GOLD, 6.0)
	var knob := Vector2(s.position.x + s.size.x * v, mid)
	c.draw_circle(knob, 18.0, UiStyle.HANJI_ON)
	c.draw_arc(knob, 18.0, 0.0, TAU, 24, UiStyle.CELADON, 3.0)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(s.position.x, mid - 26), "%d" % roundi(v * 100.0), 22,
		Color(UiStyle.PAPER, 0.8), s.size.x)
