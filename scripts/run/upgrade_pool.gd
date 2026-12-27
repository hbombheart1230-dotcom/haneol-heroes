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
	for u in upgrades:  # 다른 갈래로 잠겼으면 그 갈래 패는 빠진다 (BranchLock.blocks, 12-15). 모자라면 RunOffers가 기본 보상 패로 채운다
		if u and u.weight > 0.0 and int(stacks.get(u.id, 0)) < BranchLock.top(self, u, stacks) \
				and not BranchLock.blocks(self, u, stacks) and (not useful.is_valid() or useful.call(u)):
			pool.append(u)
	var picked: Array[UpgradeDef] = []
	var basics: Array[UpgradeDef] = []  # 한 장 뽑힌 뒤 미뤄 둔 기본 패
	var late := SkillRows.any_done(self, stacks)
	var held := &""  # 이 손의 첫 기술
	while picked.size() < count and not pool.is_empty():
		var took := _draw(rng, pool, stacks)
		if late and took.row != &"":  # 첫 기술이 완성된 뒤: 둘째 기술 자리가 같은 기술이면 남은 다른 기술의 패로 (막판이 한 기술로 몰리지 않게, 메인 12-27)
			var slot: StringName = took.mods[0].target
			if slot == held:
				var others: Array[UpgradeDef] = pool.filter(func(o: UpgradeDef) -> bool: return o.row != &"" and o.mods[0].target != held)
				if not others.is_empty():
					pool.append(took)
					took = _draw(rng, others, stacks)
					pool.erase(took)
				held = &"-"  # 한 손에 한 번만 본다
			elif held == &"":
				held = slot
			else:
				held = &"-"
		picked.append(took)
		if is_basic(took):  # 기본 패는 한 손에 한 장까지 (패 v4, 12-24)
			basics = pool.filter(is_basic)
			pool = pool.filter(func(o: UpgradeDef) -> bool: return not is_basic(o))
	while picked.size() < count and not basics.is_empty():  # 기술 패가 모자라 자리가 비었다: 약초보다 먼저 남은 기본 패 (32)
		picked.append(_draw(rng, basics, stacks))
	return BranchReward.inject(self, picked, stacks, count, useful)  # 갈래 3장째 뒤에는 갈래 변형이 반드시 한 자리


## 가중치로 하나를 뽑아 list에서 뺀다.
func _draw(rng: RandomNumberGenerator, list: Array[UpgradeDef], stacks: Dictionary) -> UpgradeDef:
	var total := 0.0
	for u in list:
		total += weight_of(u, stacks)
	var r := rng.randf() * total
	var idx := list.size() - 1
	for i in list.size():
		r -= weight_of(list[i], stacks)
		if r <= 0.0:
			idx = i
			break
	return list.pop_at(idx)


## 기본 패 = 기술 칸(탭·내닫기·충전·반격)을 건드리지 않는 패 (공격 속도·충전 시간·걸음·막기 등). 큰 변형은 해당 없음.
static func is_basic(u: UpgradeDef) -> bool:
	if u == null or u.form_of != &"" or u.mods.is_empty():
		return false
	for m in u.mods:
		if m and m.target in [&"tap", &"dash", &"charge", &"counter"]:
			return false
	return true


## 뽑기 가중치: 짝 상대를 이미 가졌으면 SynergyDef.partner_weight배 (짝이 맞기 쉽게).
func weight_of(u: UpgradeDef, stacks: Dictionary) -> float:
	var w := u.weight * BranchLock.weight(self, u, stacks) * SkillRows.pull_of(self, u, stacks)  # 잠긴 갈래 패·모으던 기술은 더 잘 뜬다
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
