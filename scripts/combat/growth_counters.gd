class_name GrowthCounters
extends RefCounted
## (탐침, 합치지 말 것) 영웅 성장 빈칸에 맞서는 적 버릇 셋 — EnemyTraits.adjust가 켜진 성질마다 부른다 (공격 중이 아닐 때).
## 노려 쏘기(기 모으기), 끝 자리 내려치기(긴 내닫기), 잔매(막기 고리). 늦게 치기는 EnemyAttackData.late_hold.


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := e.target as Player
	if p == null or not is_instance_valid(p) or e.attack == null or p.is_dead():
		return
	match t.kind:
		EnemyTraitData.Kind.PUNISH_CHARGE:
			var c := p.get_node_or_null("SkillCaster") as SkillCaster
			if c and c.is_charging() and e.attack.state == EnemyAttack.State.READY and e.attack._cooldown > t.punish_wait:
				e.attack._cooldown = t.punish_wait
		EnemyTraitData.Kind.DASH_END:
			var c2 := p.get_node_or_null("SkillCaster") as SkillCaster
			if c2 == null or not p.is_dashing() or not c2.dash_auto.walk.long_dash:
				return
			if e.attack.state != EnemyAttack.State.READY or e.attack._cooldown > 0.0 or e.attack.data.kind != EnemyAttackData.Kind.SLAM:
				return
			var end := p.dash_start_position() + p.get_dash_direction() * PlayerDash.reach_now(p)
			if end.distance_to(e.global_position) > t.dash_end_range:
				return
			if e.attack.begin_windup(e.global_position, p):
				e.attack.target_point = end
		EnemyTraitData.Kind.GUARD_BREAK:
			var g := p.get_node_or_null("Guard") as PlayerGuard
			if t.jab == null or e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining():
				return
			var want := t.jab if g and g.left > 0 else e.data.attack
			if want and e.attack.data != want:
				e.attack.data = want
