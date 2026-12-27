class_name StageSelectPress
extends RefCounted
## 전장 고르는 화면의 누름 하나 (StageSelect.press, stage_select.gd에서 나눔 — 400줄, 동작 같음): w는 what_at이 돌려준 번호.


## 칸 w를 누름 (-1 영웅 고르기·내 전장, -2 원정, -3 원정 다음 영웅, -4 난이도, -8·-9 갈래, -60-i 무한 갈래 i째 패, -10-i 칸 i 인장, -100-i 칸 i 기록 줄, 0.. 전장).
static func press(s: StageSelect, w: int) -> bool:
	if w <= -100:  # 기록 줄: 그 전장·난이도의 으뜸 다섯 두루마리
		var id: StringName = s.view_hero.campaign.slots[-100 - w].id
		s.scroll.open(id, s.shown_level(-100 - w), s.progress.stage_of(id).title if s.progress.stage_of(id) else "")
		return true
	if w <= StageSelectSide.WHAT:
		StageSelectSide.press(s, StageSelectSide.WHAT - w)
		return true
	if w <= -10:  # 인장: 그 단계로 바꿔 저장하고 바로 그 전장에 (난이도 단추에도 보인다)
		var e := s.seal_of(-10 - w)
		if e == null and s.shut_seal_of(-10 - w):  # 구매 창은 띄우지 않는다 (12-24)
			s._say(StageCardSeal.shut_note(s.shut_seal_of(-10 - w), s.progress.stage_of(s.view_hero.campaign.slots[-10 - w].id)))
			return false
		if e == null or s.shown_state(-10 - w) != CampaignProgress.State.CLEARED:  # 연 뒤 환불 등으로 잠겼으면 인장도 못 씀
			s._refresh_seals()
			s.queue_redraw()
			return false
		GameSettings.difficulty_id = e.id
		GameSettings.save_settings()
		s.hide()
		s.stage_picked.emit(s.view_hero.campaign.slots[-10 - w].id)
		return true
	match w:
		-1:
			if s.expedition:
				s.set_expedition(false)
				return true
			s.hide()
			s.change_hero.emit()
			return true
		-2:
			if FullUnlock.expedition_locked() and not OpenAll.on():  # 조건 전이어도 사 둘 수 있게 (사용자 12-22)
				StageSelectBuy.expedition(s, s.progress, s.hero)
				return false
			if not s.progress.expedition_open(s.hero) or s.others.is_empty():
				s._say(s.progress.expedition_reason(s.hero) if not s.progress.expedition_open(s.hero) else "다른 영웅이 없습니다")
				return false
			s.set_expedition(true)
			return true
		-4:
			var shut := DifficultyPick.next_locked(s.hero, s.view_hero, s.progress)
			var list := DifficultyList.get_default()
			var before := list.level_of(DifficultyUnlock.effective_id(GameSettings.difficulty_id, s.hero, s.view_hero, s.progress, list))
			var now := list.level_of(DifficultyPick.press(s.hero, s.view_hero, s.progress))  # 보이는 전장(내 전장·원정)의 열린 단계만
			if shut and FullUnlock.difficulty_locked(shut.level) and StageSelectBuy.won_any(s.progress):  # 아직 못 이겼으면 아래 여는 조건 한 줄만 (사용자 12-24)
				StageSelectBuy.difficulty(s, shut, FullUnlock.would_open(shut, s.hero, s.view_hero, s.progress))
			elif shut and now <= before:  # 닫힌 단계 앞에서 돌아옴 (사용자 18.2 "난이도 안 눌러지네"): 왜 잠겼는지 아래 줄에
				s._say("%s: %s" % [Loc.t(shut.title), Loc.t(shut.unlock_hint)])
			s._refresh_seals()  # 이김 표시·인장은 고른 단계로 (12-08)
			Feedback.ui()
			return true
		-5:
			StageSelectRush.press()
			return true
		-7:
			StageSelectRush.press_path()
			return true
		StageSelectTabs.WHAT_STAGES, StageSelectTabs.WHAT_SIDE:
			StageSelectTabs.press(s, w)
			return true
		-3:
			s.view_hero = s.others[(s.others.find(s.view_hero) + 1) % s.others.size()]
			s._refresh_seals()
			return true
	if w >= 0 and StageCardLowered.closed(s, w):
		s._say(StageCardLowered.note(s, w))  # 조용히 보통으로 낮춰 시작하지 않는다
		return false
	match s.state_of(w):
		CampaignProgress.State.PAID:
			s._ask_to_buy("이 전장은 전체판에서 열립니다")
			return false
		CampaignProgress.State.LOCKED:
			s._say("앞 전장을 이기면 열립니다")
			return false
		CampaignProgress.State.COMING:
			s._say("곧 열립니다")
			return false
	s.hide()
	s.stage_picked.emit(s.view_hero.campaign.slots[w].id)
	return true
