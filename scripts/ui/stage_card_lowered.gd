class_name StageCardLowered
extends RefCounted
## 고른 난이도가 이 전장 패에서 닫혀 있어 낮춰 뛸 때 (12-23 사용자 "한산 보통만 깼는데 명량 어려움이 딸려 열리네"):
## 난이도 단추는 화면 전체에 하나라 "어려움"으로 보여도, 판 시작 때 DifficultyUnlock.effective_id가 이 패를 한 단계 낮춘다.
## 그 사실을 말없이 두지 않는다 — 패에 작은 자물쇠와 "<단계>부터", 위 안내 줄에 "<전장>은 <단계>부터 열립니다".
## 규칙(열림 판정)은 건드리지 않고 보여 주기만 한다. 붉은 먹은 쓰지 않는다 (적 위험 전용).


## 단추에 보이는 단계의 level (단추는 전장 어느 칸에서든 열렸으면 열림으로 본다 — 구매 잠금 등으로 단추가 보통이면 보통).
static func chosen_level(sel: StageSelect) -> int:
	return StageClearShown.level_of(sel.hero, sel.view_hero, sel.progress, &"")


## 이 패의 실제로 뛸 level이 단추에 보이는 level보다 낮은가 (shown = StageClearShown.level_of).
static func lowered(shown: int, chosen: int) -> bool:
	return shown < chosen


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
	var chosen := chosen_level(sel)
	for i in sel.slot_count():
		var st := sel.state_of(i)  # 기본 상태 (낮춰 뛰는 패는 shown_state가 닫힘으로 바뀌므로 거기서 묻지 않는다)
		if (st == CampaignProgress.State.OPEN or st == CampaignProgress.State.CLEARED) and lowered(sel.shown_level(i), chosen):
			out.append(i)
	return out


## 이 패가 고른 난이도에서 닫혀 있나 (12-24 사용자 "보통만 깼는데 명량 어려움이 열려 있다" 되풀이): 닫힌 패는 잠긴 패처럼 그려지고
## 눌러도 판이 시작되지 않는다 (예전엔 조용히 보통으로 낮춰 시작했다). 난이도 단추가 보통이면 어느 패도 닫히지 않는다.
static func closed(sel: StageSelect, i: int) -> bool:
	return cards(sel).has(i)


## 닫힌 패의 한 줄 ("명량을 보통으로 이기면 열림").
static func note(sel: StageSelect, i: int) -> String:
	var slot: CampaignSlot = sel.view_hero.campaign.slots[i]
	var st := sel.progress.stage_of(slot.id)
	return hint(st.title if st and st.title != "" else slot.title, sel.shown_level(i))


## 위쪽 안내 줄 (낮춰 뛰는 패가 있을 때, 없으면 "").
static func line(sel: StageSelect) -> String:
	var l := cards(sel)
	if l.is_empty():
		return ""
	return note(sel, l[0])


## 한 줄: "<전장 이름>을 <단계>로 이기면 열림" (그 칸에서 지금 뛸 수 있는 단계로 이겨야 위 단계가 열린다).
static func hint(title: String, shown: int) -> String:
	var t := Loc.t(title)
	var lv := level_title(shown)
	if Loc.english:
		return Loc.t("Win %s on %s to open") % [t, lv]
	return "%s%s %s%s 이기면 열림" % [t, Josa.reul(t), lv, Josa.ro(lv)]
