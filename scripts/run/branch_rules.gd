class_name BranchRules
extends RefCounted
## 갈래 고유 규칙 켜고 끄기 (사용자 12-14 '다'). RunBuild.apply가 패를 적용할 때마다 다시 센다. 순수 계산 + SynergyState.active 손질.
## 켜짐: 갈래 잠금이 켜져 있으면 잠긴 갈래의 규칙만 (잠금이 풀리면 꺼짐). 잠금을 끈 판이면 일반 패 UpgradeFormsData.rule_at장 이상인 갈래.
## 규칙 끔(UpgradeFormsData.rules_on, 시뮬 짝·시험만)이면 아무것도 안 켠다.

## BranchRule → 단계 (rule_at을 넘은 일반 패 수).
static var _levels := {}
## BranchRule → {가진 패 id: true} (켜져 있을 때만, 꼬임용).
static var _held := {}


## 지금 켜질 갈래들.
static func on_branches(pool: UpgradePool, stacks: Dictionary) -> Array[BranchDef]:
	var out: Array[BranchDef] = []
	var d := UpgradeFormsData.get_default()
	if pool == null or not d.rules_on:
		return out
	var l := BranchLock.locked(pool, stacks)
	for br in pool.branches:
		if br == null or br.rule == null or br.rule.effect == null:
			continue
		if d.lock_on and not CardFree.on:  # 곁 모드: 잠금이 없으니 일반 패 수로 두 갈래 다
			if br.id == l:
				out.append(br)
		elif BranchReward.count(pool, br, stacks) >= d.rule_at:
			out.append(br)
	return out


## 고른 패로 규칙을 켜고 끈다. 새로 켜진 규칙(SynergyDef)을 돌려준다.
static func refresh(pool: UpgradePool, stacks: Dictionary) -> Array[SynergyDef]:
	var fresh: Array[SynergyDef] = []
	if pool == null:
		return fresh
	var want := on_branches(pool, stacks)
	var at := UpgradeFormsData.get_default().rule_at
	for br in pool.branches:
		if br == null or br.rule == null or br.rule.effect == null:
			continue
		var on := want.has(br)
		if on and not SynergyState.active.has(br.rule):
			SynergyState.active.append(br.rule)
			fresh.append(br.rule)
		elif not on:
			SynergyState.active.erase(br.rule)
		_levels[br.rule.effect] = maxi(BranchReward.count(pool, br, stacks) - at, 0) if on else 0
		var held := {}
		if on:
			for u in pool.upgrades:
				if u and u.branch == br.id and int(stacks.get(u.id, 0)) > 0:
					held[u.id] = true
		_held[br.rule.effect] = held
	return fresh


## 그 갈래의 규칙이 켜져 있나.
static func is_on(br: BranchDef) -> bool:
	return br != null and br.rule != null and SynergyState.active.has(br.rule)


static func level_of(rule: SynergyEffect) -> int:
	return int(_levels.get(rule, 0))


## 규칙이 켜져 있고 그 갈래 패 card를 가졌나.
static func holds(rule: SynergyEffect, card: StringName) -> bool:
	return (_held.get(rule, {}) as Dictionary).has(card)


## 판 시작 (SynergyState.reset): 단계와 판 전체 상태(밀리는 적 수)를 비운다. 적마다 상태는 적 meta라 적과 함께 사라진다.
static func reset() -> void:
	_levels.clear()
	_held.clear()
	BranchRuleTide.clear_live()
	BranchRuleCrack.clear_live()
	BranchRuleBolt.clear_live()
	BranchRuleEcho.clear_live()
	BranchRuleStars.clear_live()
	BranchRuleEgg.clear_live()
	BranchRulePool.clear_live()
