class_name SettingsRelease
extends RefCounted
## 설정 화면에서 손을 뗀 때 (SettingsScreen.handle_touch의 뗌 쪽, settings_screen.gd에서 나눔 — 400줄, 동작 같음).
## 누른 손가락과 같은 index일 때만 부른다: 밀대 놓기·나가기 확인·단추·줄 누름.


static func apply(s: SettingsScreen, pos: Vector2) -> void:
	if s._drag_row != &"":
		s._drag_row = &""
		Feedback.ui()  # 크기 손잡이를 놓으면 그 크기로 한 번 들려준다
		return
	if s._confirming or s._on_button(pos):
		Feedback.ui_leaving()
	if s._confirming:
		if s.confirm_yes_rect().has_point(pos):
			s._confirming = false
			s.close()
			s.exit_confirmed.emit(&"replay" if s._replaying else s.exit_mode)
		elif s.confirm_no_rect().has_point(pos) or not s.confirm_rect().has_point(pos):
			s._confirming = false
			s.queue_redraw()
		return
	if SettingsFoot.press(s, pos):
		return
	if s.replay_rect().grow_individual(8, 8, 8, 8).has_point(pos):
		s._replaying = true
		s._confirming = true
		s.queue_redraw()
		return
	if s.exit_rect().has_point(pos):
		s._replaying = false
		s._confirming = true
		s.queue_redraw()
		return
	if s.close_rect().has_point(pos) or not s.panel_rect().has_point(pos):
		s.close()
		return
	for i in SettingsScreen.ROWS.size():
		if SettingsScreen.SENSE_ROWS.has(SettingsScreen.ROWS[i]):
			var k := SettingsSense.hit(s.row_rect(i), pos)  # 한 번 누르면 바로 그 단계 (단추 밖은 아무 일 없음)
			if k >= 0:
				s.set_value(SettingsScreen.ROWS[i], k)
		elif not SettingsScreen.SLIDERS.has(SettingsScreen.ROWS[i]) and s.row_rect(i).has_point(pos):
			s.set_value(SettingsScreen.ROWS[i], int(s.value_of(SettingsScreen.ROWS[i])) + 1 if s.is_cycle(SettingsScreen.ROWS[i]) else not bool(s.value_of(SettingsScreen.ROWS[i])))
