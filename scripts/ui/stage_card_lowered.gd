class_name StageCardLowered
extends RefCounted
## 고른 난이도가 이 전장 패에서 닫혀 있어 낮춰 뛸 때 (12-23 사용자 "한산 보통만 깼는데 명량 어려움이 딸려 열리네"):
## 난이도 단추는 화면 전체에 하나라 "어려움"으로 보여도, 판 시작 때 DifficultyUnlock.effective_id가 이 패를 한 단계 낮춘다.
## 그 사실을 말없이 두지 않는다 — 패에 작은 자물쇠와 "<단계>부터", 위 안내 줄에 "<전장>은 <단계>부터 열립니다".
## 규칙(열림 판정)은 건드리지 않고 보여 주기만 한다. 붉은 먹은 쓰지 않는다 (적 위험 전용).


## 고른 단계(단추에 보이는 쪽)의 level. 단추도 같은 기준으로 그리므로 "전장 어디서든 열렸으면" 열린 단계가 아니라 고른 값 그대로.
static func chosen_level(list: DifficultyList) -> int:
	return maxi(list.level_of(GameSettings.difficulty_id), 0)


## 이 패의 실제로 뛸 level이 고른 level보다 낮은가 (shown = StageClearShown.level_of).
static func lowered(shown: int, list: DifficultyList = null) -> bool:
	var l := list if list else DifficultyList.get_default()
	return l != null and shown < chosen_level(l)


## 실제로 뛸 단계 이름 ("보통").
static func level_title(shown: int, list: DifficultyList = null) -> String:
	var l := list if list else DifficultyList.get_default()
	for e in l.entries:
		if e and e.level == shown:
			return Loc.t(e.title)
	return ""


## 낮춰 뛰는 패 번호들 (보이는 패만: 출전·이김).
static func cards(sel: StageSelect) -> Array[int]:
	var out: Array[int] = []
	for i in sel.slot_count():
		var st := sel.shown_state(i)
		if (st == CampaignProgress.State.OPEN or st == CampaignProgress.State.CLEARED) and lowered(sel.shown_level(i)):
			out.append(i)
	return out


static func draw_cards(c: CanvasItem, sel: StageSelect) -> void:
	for i in cards(sel):
		draw(c, sel.card_rect(i), sel.shown_level(i))


## 위쪽 안내 줄 (낮춰 뛰는 패가 있을 때, 없으면 "").
static func line(sel: StageSelect) -> String:
	var l := cards(sel)
	if l.is_empty():
		return ""
	var slot: CampaignSlot = sel.view_hero.campaign.slots[l[0]]
	var st := sel.progress.stage_of(slot.id)
	return hint(st.title if st and st.title != "" else slot.title, sel.shown_level(l[0]))


## 패 오른쪽 아래 작은 자물쇠 + "<단계>부터" (상태 도장·단추 아래).
static func draw(c: CanvasItem, r: Rect2, shown: int) -> void:
	var line := Loc.t("%s부터") % level_title(shown)
	var w := UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var x := r.end.x - 80.0 - (w + 18.0) * 0.5
	var y := r.end.y - 18.0
	DifficultyPick.lock_icon(c, Vector2(x + 6.0, y - 6.0), Color(UiStyle.PAPER, 0.75))
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x + 18.0, y), line, 18, Color(UiStyle.PAPER, 0.8), -1, Color(0, 0, 0, 0.7), 3)


## 위쪽 안내 줄: 첫 번째로 낮춰 뛰는 패 기준 "<전장 이름>은 <단계>부터 열립니다" (없으면 "").
static func hint(title: String, shown: int) -> String:
	var t := Loc.t(title)
	return Loc.t("%s%s %s부터 열립니다") % [t, "" if Loc.english else Josa.eun(t), level_title(shown)]
