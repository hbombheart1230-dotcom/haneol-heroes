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
	UiStyle.text(s, UiStyle.TITLE_FONT, Vector2(184, 134), h.display_name, 58, UiStyle.GOLD, -1)
	if s.expedition:
		UiStyle.button(s, s.next_rect(), "▶ 다음 영웅의 전장", StageSelect.NEXT_PX, s.press_what() == -3)
	else:
		_growth(s)
	UiStyle.button(s, s.change_rect(), s.change_label(), StageSelect.CHANGE_PX)


## 이름 아래 성장 줄: 한 줄, 길면 (영어) 두 줄. 시험판 '대장 바로'를 켰으면 그 단추 왼쪽까지만.
static func _growth(s: StageSelect) -> void:
	var vp := s._vp()
	var right := StageSelectRush.path_rect(vp).position.x if StageSelectRush.shown() and BossRush.armed else vp.x
	var got := UpgradeCards.wrap_fit(UiStyle.BODY_FONT, s.growth_line(), UiStyle.BODY_PX, right - 188.0 - 16.0, 2, UiStyle.NOTE_PX)
	var lines: PackedStringArray = got[0]
	for i in lines.size():
		var y := 178.0 if lines.size() == 1 else 170.0 + i * 31.0
		UiStyle.text(s, UiStyle.BODY_FONT, Vector2(188, y), lines[i].trim_prefix("· ").trim_suffix(" ·"), got[1], Color(UiStyle.PAPER, 0.8), -1, Color(0, 0, 0, 0.6), 3)


static func build(s: StageSelect) -> void:
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40.0)
		s._head_pts.append(StageSelect.HEAD + d * StageSelect.HEAD_R)
		s._head_uvs.append(Vector2(0.5, 0.5) + d * 0.5)


## 제목 아래 안내 한 줄: 원정 설명 > 고른 난이도가 닫힌 패 > 새로 열린 영웅 (금빛) > 인장 뜻 (처음 한 번) > 앞 전장부터 (잠긴 칸이 있을 때만).
static func draw_hint(s: StageSelect, at: Vector2, room: float, view_w: float) -> void:
	var gold := false
	var line := StageCardLowered.line(s)  # 고른 난이도가 닫힌 패는 까닭을 말해 준다 (12-23)
	if s.expedition:
		line = Loc.t("%s, 다른 영웅의 전장에 나선다 · 단추나 초상을 누르면 다음 영웅") % Loc.t(s.hero.display_name)
	elif line.is_empty():
		line = HeroUnlock.waiting_line(s.others)  # 새로 열린 영웅을 아직 안 만났다 (12-24)
		gold = line != ""
		if line == "" and s._seal_hint:
			line = StageCardSeal.hint_line(s._seal_hint, LookTier.of(s.hero.id))
		elif line == "" and range(s.slot_count()).any(func(i: int) -> bool: return s.state_of(i) == CampaignProgress.State.LOCKED):
			line = "앞 전장을 이기면 다음 전장이 열린다"
	StageSelectRush.draw_hint(s, at, line, room, view_w, gold)
