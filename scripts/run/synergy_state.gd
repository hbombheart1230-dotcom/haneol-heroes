class_name SynergyState
extends RefCounted
## 이번 판에 켜진 짝 (SynergyDef). RunBuild가 패를 적용할 때마다 다시 센다. 판이 시작되면 비운다.

static var active: Array[SynergyDef] = []
## 새로 맞아 아직 띄우지 않은 짝 (SynergyBanner가 하나씩 꺼낸다).
static var announce: Array[SynergyDef] = []
## 이번 판 난이도 (0 보통·1 어려움·2 지옥, StageApply가 판 시작에 넣는다). 짝은 SynergyDef.min_level부터.
static var level: int = 0


static func reset() -> void:
	active.clear()
	announce.clear()
	BranchRules.reset()


## pool의 짝 중 stacks(고른 패)로 맞은 것을 켠다. 새로 켜진 짝을 돌려준다.
static func refresh(pool: UpgradePool, stacks: Dictionary) -> Array[SynergyDef]:
	var fresh: Array[SynergyDef] = []
	if pool == null:
		return fresh
	for s in pool.synergies:
		if s and not active.has(s) and s.met(stacks):
			active.append(s)
			fresh.append(s)
			if s.announce:
				announce.append(s)
	return fresh


static func is_active(id: StringName) -> bool:
	for s in active:
		if s.id == id:
			return true
	return false


static func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	for s in active:
		dmg = s.effect.adjust(ctx, en, dmg)
	return dmg


static func on_hit(ctx: SkillContext, en: Enemy, dmg: int) -> void:
	for s in active:
		s.effect.on_hit(ctx, en, dmg)


static func on_melee(player: Player, en: Enemy, dmg: int) -> int:
	for s in active:
		dmg = s.effect.on_melee(player, en, dmg)
	return dmg


static func on_projectile_hit(ctx: SkillContext, p: Projectile, en: Enemy) -> void:
	for s in active:
		s.effect.on_projectile_hit(ctx, p, en)


## 기술 발동 직전: 켜진 짝이 덧붙일 진행 (첫 것 하나).
static func on_cast(ctx: SkillContext, charge: float) -> SkillRun:
	for s in active:
		var r := s.effect.on_cast(ctx, charge)
		if r:
			return r
	return null


## 기술이 나간 직후: 맞힌 뒤에 나가는 짝이 본다.
static func after_cast(ctx: SkillContext, run: SkillRun) -> void:
	for s in active:
		s.effect.after_cast(ctx, run)
