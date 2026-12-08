class_name BranchReward
extends RefCounted
## 갈래 변형 (사용자 12-08 카드 개편 '가', 조각 3): 같은 갈래 일반 패를 BranchDef.reward_at장(기본 3) 모으면
## 그 갈래의 변형 패(BranchDef.reward, 기술 모양이 바뀌는 큰 패)가 다음 고르기에 반드시 한 자리 뜬다 (아직 안 골랐으면).
## 순수 계산 — UpgradePool.roll이 부른다 (게임·시뮬 같은 길). reward가 빈 갈래는 아무것도 안 한다.


## 이 갈래 일반 패를 고른 수 (단계 합, 갈래 변형 자신은 빼고).
static func count(pool: UpgradePool, br: BranchDef, stacks: Dictionary) -> int:
	var n := 0
	if pool == null or br == null:
		return 0
	for u in pool.upgrades:
		if u and u.branch == br.id and u != br.reward:
			n += int(stacks.get(u.id, 0))
	return n


## 지금 반드시 띄울 갈래 변형 (여럿이면 앞 갈래 먼저). 없으면 null.
static func due(pool: UpgradePool, stacks: Dictionary, useful: Callable = Callable()) -> UpgradeDef:
	if pool == null:
		return null
	for br in pool.branches:
		if br == null or br.reward == null or int(stacks.get(br.reward.id, 0)) >= br.reward.max_stacks:
			continue
		if count(pool, br, stacks) >= br.reward_at and (not useful.is_valid() or useful.call(br.reward)):
			return br.reward
	return null


## 뽑은 패에 갈래 변형을 한 자리 넣는다: 이미 있으면 그대로, 자리가 남으면 더하고, 꽉 찼으면 다른 갈래(없으면 맨 뒤) 패와 바꾼다.
static func inject(pool: UpgradePool, picked: Array[UpgradeDef], stacks: Dictionary, count_max: int,
		useful: Callable = Callable()) -> Array[UpgradeDef]:
	var r := due(pool, stacks, useful)
	if r == null or picked.has(r) or count_max <= 0:
		return picked
	if picked.size() < count_max:
		picked.append(r)
		return picked
	var at := picked.size() - 1
	for i in range(picked.size() - 1, -1, -1):  # 같은 갈래 패는 남기고 (모으던 길) 다른 갈래·공용 패 자리를
		if picked[i].branch != r.branch:
			at = i
			break
	picked[at] = r
	return picked
