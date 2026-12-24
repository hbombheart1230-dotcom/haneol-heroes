class_name StageSelectBuy
extends RefCounted
## 전장 고르기의 구매 안내 (난이도·원정 단추, 사용자 12-22): 조건을 못 채웠어도 사 둘 수 있게 창을 열고, 사기 전에 조건을 보인다.
## sel = StageSelect (고리 없게 형 없이 받는다).


## 어느 영웅으로든 한 전장이라도 이긴 적이 있나. 한 번도 못 이긴 사람이 난이도 단추를 누르면 (쉽게 하려고) 구매 창을 띄우지 않는다.
static func won_any(progress: CampaignProgress) -> bool:
	return progress != null and progress.cleared.values().any(func(ids: Variant) -> bool: return not PackedStringArray(ids).is_empty())


## 전체판에서 열리는 난이도 e가 닫혀 있을 때 (이긴 적이 있는 사람만, won_any).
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
