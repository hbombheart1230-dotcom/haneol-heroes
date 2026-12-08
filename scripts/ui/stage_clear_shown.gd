class_name StageClearShown
extends RefCounted
## 전장 패의 이김 표시는 고른 난이도로 (사용자 12-08 "보통·어려움·지옥을 바꿔도 보통에서 깬 판은 다 '이김'으로 나오네"):
## 패마다 그 칸에서 실제로 뛸 단계(DifficultyUnlock.effective_id — 고른 단계가 그 칸에서 아직 안 열렸으면 열린 단계로 낮춤)를 보고,
## 그 단계로 이긴 전장만 "이김" (DifficultyUnlock.cleared_at: 보통은 난이도별 기록 전의 이긴 전장 hero_cleared도 셈 = 옛 저장은 보통).
## 보통으로만 이긴 패는 어려움을 고르면 "출전" (아직). 여는 규칙·다음 전장 열림은 그대로 (CampaignProgress의 CLEARED = 보통 이김).


## 이 칸에서 뛸 단계 (0 보통·1 어려움·2 지옥).
static func level_of(hero: HeroData, owner: HeroData, progress: CampaignProgress, stage_id: StringName) -> int:
	var list := DifficultyList.get_default()
	if list == null:
		return 0
	return maxi(list.level_of(DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, owner, progress, list, stage_id)), 0)


## 보이는 상태: 이김(CLEARED)인데 그 단계로는 아직 안 이겼으면 출전(OPEN). 나머지는 그대로.
static func state(base: CampaignProgress.State, hero: HeroData, level: int, stage_id: StringName) -> CampaignProgress.State:
	if base != CampaignProgress.State.CLEARED or hero == null or level <= 0:
		return base
	return base if DifficultyUnlock.cleared_at(hero.id, level).has(String(stage_id)) else CampaignProgress.State.OPEN
