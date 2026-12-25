class_name BranchLock
extends RefCounted
## 갈래 잠금 (사용자 12-13 '추천' 2): 한 갈래 일반 패가 UpgradeFormsData.lock_at장 이상이고 다른 갈래보다 많으면 그 갈래로 잠긴다.
## 잠기면: 그 갈래 패 뽑기 × lock_weight (UpgradePool.weight_of), 반대 갈래의 갈래 변형은 닫힘 (BranchReward.due), 반대 갈래 일반 패도 안 뜸 (blocks, 12-15),
## 그 갈래 패는 기술당 패 상한에 막히지 않음 (RunBuild.card_capped). 상태를 따로 두지 않고 고른 패 수(stacks)로만 센다 —
## 잠긴 갈래가 더 잘 뽑히므로 앞선 채로 남는다. 순수 계산.


## 잠긴 갈래 id (없으면 빈 이름). 규칙을 끄면 늘 빈 이름.
static func locked(pool: UpgradePool, stacks: Dictionary) -> StringName:
	var rules := UpgradeFormsData.get_default()
	if pool == null or not rules.lock_on or pool.branches.size() < 2 or CardFree.on:  # 곁 모드: 잠기지 않는다
		return &""
	var best: BranchDef = null
	var best_n := -1
	var tie := false
	for br in pool.branches:
		if br == null:
			continue
		var n := BranchReward.count(pool, br, stacks)
		if n > best_n:
			best = br
			best_n = n
			tie = false
		elif n == best_n:
			tie = true
	if best == null or tie or best_n < rules.lock_at:
		return &""
	return best.id


## 이 갈래가 잠긴 갈래가 아닌 쪽으로 닫혔나 (다른 갈래가 잠김).
static func shut(pool: UpgradePool, branch: StringName, stacks: Dictionary) -> bool:
	var l := locked(pool, stacks)
	return l != &"" and branch != &"" and branch != l


## 이 패가 반대 갈래로 잠겨 뽑기 더미에서 빠지나 (lock_shuts_cards, 공용 패는 해당 없음). UpgradePool.roll이 부른다.
static func blocks(pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> bool:
	return u != null and UpgradeFormsData.get_default().lock_shuts_cards and shut(pool, u.branch, stacks)


## 뽑기 가중 배율 (잠긴 갈래 패면 lock_weight, 아니면 1).
static func weight(pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> float:
	if u == null or u.branch == &"":
		return 1.0
	return UpgradeFormsData.get_default().lock_weight if locked(pool, stacks) == u.branch else 1.0


## 이 패의 이번 판 최대 단계: 잠긴 갈래 일반 패(여러 단계 패)면 UpgradeFormsData.lock_extra_stacks만큼 더 (12-16 '가').
static func top(pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> int:
	if u == null:
		return 0
	if u.row != &"":  # 두 줄 셈: 난이도의 한 줄 장 수 (갈래 덤 없음)
		return SkillRows.full()
	if u.max_stacks <= 1 or u.branch == &"" or (locked(pool, stacks) != u.branch and not CardFree.on):  # 곁 모드: 두 갈래 다 끝까지
		return u.max_stacks
	return u.max_stacks + maxi(UpgradeFormsData.get_default().lock_extra_stacks, 0)


## 이 패가 기술당 패 상한을 넘어도 되나 (잠긴 갈래 패 + lock_lifts_cap).
static func lifts_cap(pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> bool:
	return u != null and u.branch != &"" and UpgradeFormsData.get_default().lock_lifts_cap and locked(pool, stacks) == u.branch
