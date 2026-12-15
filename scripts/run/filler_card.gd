class_name FillerCard
extends UpgradeDef
## 기본 보상 패 (사용자 12-15 '나'): 고를 강화 패가 모자라거나 바닥났을 때 채우는 네 영웅 공통 패 (FillerCards).
## 판 안에서 바로 쓰고 끝난다 — 능력치를 올리지 않고 판 밖으로 남는 것도 없다 (mods 비움, 단계 글 없음).
## 수치는 data/upgrades/filler_cards.tres. 설명 글의 숫자는 amount()와 같아야 한다 (시험 test_filler_cards).

## 패 띠 낱말·색의 종류 (UpgradeReadoutData.kind_words의 열쇠, 예: recover "회복", block "막기"). 비면 기본 종류.
@export var kind: StringName = &""
## 고르면 최대 체력의 이만큼 채운다 (0 = 없음).
@export var heal_ratio: float = 0.0
## 고르면 다음 숨 고르기까지 막기를 이만큼 더 (PlayerGuard.bonus, 0 = 없음).
@export var guard_extra: int = 0


## 설명 글에 들어갈 숫자 (회복이면 퍼센트, 덧막기면 횟수).
func amount() -> int:
	return roundi(heal_ratio * 100.0) if heal_ratio > 0.0 else guard_extra


## 고른 순간 (RunOffers.on_upgrade_chosen). 반환: 쓴 것이 있으면 true.
func use(p: Player) -> bool:
	if p == null or p.is_dead():
		return false
	var did := false
	if heal_ratio > 0.0 and p.health:
		RunLevels.heal_by(p, maxi(roundi(p.health.max * heal_ratio), 1))  # 가득 찬 채면 숫자 없음
		did = true
	if guard_extra > 0:
		PlayerGuard.add_bonus(p, guard_extra)
		did = true
	return did
