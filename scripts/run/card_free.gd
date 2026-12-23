class_name CardFree
extends RefCounted
## 곁 모드(끝없는 싸움·적장 사냥)의 패 규칙 (사용자 12-23 "패도 갈림없이 그냥 둘다 다 끝까지 할수있게"): 켜지면
##   갈래 잠금 없음 (BranchLock.locked가 늘 빈 이름 → 반대 갈래 패·갈래 변형이 계속 나오고 뽑기 치우침도 없음),
##   두 갈래 규칙이 같이 켜짐 (BranchRules.on_branches), 갈래 패는 둘 다 한 단계 더 (BranchLock.top),
##   기술당 패 상한 없음 (RunBuild.card_capped), 형은 한 칸에 하나가 아니라 다 (FormPick), 모습 단계는 맨 위까지 (SkillGrowthData.mode_cap),
##   일반 패가 바닥나면 남은 큰 변형을 낸다 (RunOffers) — 다 익히면 고르는 창 없이 이어 간다.
## 판을 차릴 때마다 StageApply가 정한다 (보통 전장 = 끔). 보통 전장의 규칙은 이 값이 꺼져 있으면 예전 그대로다.

static var on := false
## 범위 끝 (SkillGrowthData.free_* : 반지름 340·길이 700, '가장 넓음', 띠 끝 옅게)을 곁 모드가 아닌 판에도 켜는 줄 (12-23 메인, 영웅 균형 쪽이 켠다).
## 지금은 아무도 안 켠다 = 보통 전장은 예전 그대로. 패 규칙(위)과는 따로다.
static var cap_all := false


## 이 판에서 맞는 범위의 끝이 걸리는지 (곁 모드이거나 cap_all).
static func range_capped() -> bool:
	return on or cap_all
