class_name ContactRule
extends RefCounted
## 몸이 닿았을 때 영웅이 받는 접촉 피해 (Player._touching_damage). CombatFeelData.trash_contact_damage가 꺼져 있으면
## 잡몹(등급 TRASH)은 0 — 예고한 공격으로만 맞는다. 정예·우두머리급은 늘 제 contact_damage.


static func damage(e: Enemy) -> int:
	if e == null:
		return 0
	if not Feedback.feel_data().trash_contact_damage and e.reaction != null and e.reaction.tier == HitReaction.Tier.TRASH:
		return 0
	return e.contact_damage
