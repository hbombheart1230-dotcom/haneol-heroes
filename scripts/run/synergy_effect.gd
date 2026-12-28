class_name SynergyEffect
extends Resource
## 짝 효과의 공통 틀. 기술 명중(SkillContext.hit), 기술 탄 명중(on_projectile_hit), 기술 발동(on_cast)에서 불린다.
## 하위 효과(SynergyMark 등)가 필요한 쪽만 덮어쓴다.


## 기술 명중 직전: 넣을 피해를 돌려준다 (그대로면 dmg).
func adjust(_ctx: SkillContext, _en: Enemy, dmg: int) -> int:
	return dmg


## 기술 탄(투사체)이 적에게 닿은 뒤 (탄 피해는 이미 들어갔다).
func on_projectile_hit(_ctx: SkillContext, _p: Projectile, _en: Enemy) -> void:
	pass


## 기술 명중의 피해가 들어간 뒤 (SkillContext.hit, 날림 주사위보다 먼저). 갈래 규칙 물살이 쓴다 (죽었으면 안 민다).
func on_hit(_ctx: SkillContext, _en: Enemy, _dmg: int) -> void:
	pass


## 기본 칼(근접 평타, MeleeStrike)이 적에게 닿기 직전: 넣을 피해를 돌려준다 (그대로면 dmg). 갈래 규칙 칼자국이 쓴다.
func on_melee(_player: Player, _en: Enemy, dmg: int) -> int:
	return dmg


## 기술이 나가기 직전 (SkillCaster.cast, ctx.skill은 정해짐). 덧붙는 진행(이어 치기·여진 등)이 있으면 돌려준다.
func on_cast(_ctx: SkillContext, _charge: float) -> SkillRun:
	return null


## 기술이 나간 직후 (run.hits로 맞혔는지 안다). 맞힌 뒤에야 나가는 짝(울돌목의 용)이 쓴다.
func after_cast(_ctx: SkillContext, _run: SkillRun) -> void:
	pass
