class_name UpgradePool
extends Resource
## 영웅 하나의 성장 선택지 목록 (영웅 데이터에서 참조).

@export var upgrades: Array[UpgradeDef] = []
## 패 짝 (둘 다 가지면 맞물리는 효과, SynergyDef). 비어 있으면 없음.
@export var synergies: Array[SynergyDef] = []
## 이 영웅의 갈래 둘 (BranchDef, 일반 패의 UpgradeDef.branch가 가리킴). 비어 있으면 갈래 없음.
@export var branches: Array[BranchDef] = []


## 패의 갈래 (없거나 공용이면 null).
func branch_of(u: UpgradeDef) -> BranchDef:
	if u == null or u.branch == &"":
		return null
	for b in branches:
		if b and b.id == u.branch:
			return b
	return null


## 아직 최대로 고르지 않은 것 중 가중치로 count개를 겹치지 않게 뽑는다.
## useful(u) -> bool을 주면 false인 패(상한에 닿아 헛된 패, UpgradeEffect.useful)는 뺀다.
func roll(rng: RandomNumberGenerator, stacks: Dictionary, count: int, useful: Callable = Callable()) -> Array[UpgradeDef]:
	var pool: Array[UpgradeDef] = []
	var shut: Array[UpgradeDef] = []  # 다른 갈래로 잠겨 빠진 패 (BranchLock.blocks, 12-15)
	for u in upgrades:
		if u and u.weight > 0.0 and int(stacks.get(u.id, 0)) < u.max_stacks 				and (not useful.is_valid() or useful.call(u)):
			if BranchLock.blocks(self, u, stacks):
				shut.append(u)
			else:
				pool.append(u)
	if pool.is_empty():  # 잠긴 갈래·공용 패가 다 찼을 때만: 고르기를 버리지 않게 닫힌 패로 채운다
		pool = shut
	var picked: Array[UpgradeDef] = []
	while picked.size() < count and not pool.is_empty():
		var total := 0.0
		for u in pool:
			total += weight_of(u, stacks)
		var r := rng.randf() * total
		var idx := pool.size() - 1
		for i in pool.size():
			r -= weight_of(pool[i], stacks)
			if r <= 0.0:
				idx = i
				break
		picked.append(pool[idx])
		pool.remove_at(idx)
	return BranchReward.inject(self, picked, stacks, count, useful)  # 갈래 3장째 뒤에는 갈래 변형이 반드시 한 자리


## 뽑기 가중치: 짝 상대를 이미 가졌으면 SynergyDef.partner_weight배 (짝이 맞기 쉽게).
func weight_of(u: UpgradeDef, stacks: Dictionary) -> float:
	var w := u.weight * BranchLock.weight(self, u, stacks)  # 잠긴 갈래 패는 더 잘 뜬다 (갈래 잠금)
	for syn in synergies:
		if syn and syn.open() and syn.needs.has(u.id) and not syn.met(stacks) and syn.holds_other(u.id, stacks):
			w *= syn.partner_weight
	return w


## 이 패를 고르면 맞는 짝 (나머지 패를 모두 가졌을 때). 없으면 null. 패 고르기 화면의 "짝: …" 한 줄.
func completes(u: UpgradeDef, stacks: Dictionary) -> SynergyDef:
	for syn in synergies:
		if syn and syn.open() and syn.needs.has(u.id) and not syn.met(stacks) and syn.holds_all_but(u.id, stacks):
			return syn
	return null
