class_name StageSelectBuy
extends RefCounted
## 전장 고르기의 구매 안내 (난이도·원정 단추, 사용자 12-22): 조건을 못 채웠어도 사 둘 수 있게 창을 열고, 사기 전에 조건을 보인다.
## sel = StageSelect (고리 없게 형 없이 받는다).


## 전체판에서 열리는 난이도 e가 닫혀 있을 때.
static func difficulty(sel: Control, e: DifficultyData, ready: bool) -> void:
	var why := Loc.t("%s은 전체판에서 열립니다") % Loc.t(e.title)
	if ready:
		sel._ask_to_buy(why)
	else:
		sel._ask_to_buy(why, e.buy_condition, "%s: %s" % [Loc.t(e.title), Loc.t(e.unlock_hint)])


## 원정: hero의 자기 전장 조건.
static func expedition(sel: Control, progress: CampaignProgress, hero: HeroData) -> void:
	var why := "원정은 전체판에서 열립니다"
	if progress.expedition_needs_met(hero):
		sel._ask_to_buy(why)
	else:
		sel._ask_to_buy(why, progress.buy_condition(hero), progress.condition_reason(hero))
