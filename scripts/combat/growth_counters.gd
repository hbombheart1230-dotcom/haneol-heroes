class_name GrowthCounters
extends RefCounted
## 영웅 성장에 맞서는 적 버릇 넷 (EnemyTraitData LATE_STRIKE·PUNISH_CHARGE·DASH_END·GUARD_BREAK). EnemyTraits.adjust가 켜진 성질마다
## 공격 중이 아닐 때 부른다. 체력·피해·예고 길이는 그대로 — 언제·어디를 치는지만 바뀐다. 켬은 성질 데이터(min_level·normal_from_wave).
## 판단은 순수 함수(want_*)로 나눠 시험에서 직접 부른다.

## 끝 자리 내려치기: 긴 내닫기를 본 뒤 이 초 안에 내려앉았을 때만 친다.
const LANDED_WINDOW := 0.3


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := e.target as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	match t.kind:
		EnemyTraitData.Kind.LATE_STRIKE:
			e.attack.late_hold = t.late_hold
		EnemyTraitData.Kind.PUNISH_CHARGE:
			var c := p.get_node_or_null("SkillCaster") as SkillCaster
			if c and c.is_charging():
				e.attack.hurry(t.punish_wait)
		EnemyTraitData.Kind.DASH_END:  # 긴 내닫기가 내려앉은 자리에 바로 내려치기 (예측하지 않음: 내닫기는 겨눔 보정·첫 적에서 멈춤으로 휜다)
			var c2 := p.get_node_or_null("SkillCaster") as SkillCaster
			if c2 != null and p.is_dashing() and c2.dash_auto.walk.long_dash:
				e.set_meta(&"long_dash_seen", EnemyAttack.now_sec())
				return
			if not e.has_meta(&"long_dash_seen") or p.is_dashing():
				return
			var seen: float = e.get_meta(&"long_dash_seen")
			e.remove_meta(&"long_dash_seen")
			if EnemyAttack.now_sec() - seen > LANDED_WINDOW:  # 바빴던 사이 내려앉은 건 늦게 치지 않는다
				return
			e.attack.shot_lead_k = 0.0  # 끝 자리는 그 자리 그대로 (내닫기 끝 미끄럼으로 앞질러 겨누지 않게, 다음 틱 성질이 되돌림)
			if want_dash_end(e.attack, true, e.global_position, p.global_position, t.dash_end_range) and e.attack.begin_windup(e.global_position, p):
				EnemyActions.on_windup(e)  # 예고 소리·함께 터질 표시 (tick 밖에서 시작해 Enemy가 못 본다)
		EnemyTraitData.Kind.GUARD_BREAK:
			var g := p.get_node_or_null("Guard") as PlayerGuard
			if not e.has_meta(&"base_attack"):  # 원래 공격 (움직임 버릇의 공격일 수도 있다, EnemySetup)
				e.set_meta(&"base_attack", e.attack.data)
			var d := want_attack(e.attack, t.jab, e.get_meta(&"base_attack") as EnemyAttackData, g != null and g.left > 0)
			if d:
				e.attack.data = d


## 끝 자리 내려치기를 지금 걸지: 긴 내닫기가 막 끝남, 쉬는 중이 아님, 자기 공격이 내려치기, 내려앉은 자리가 range 안.
static func want_dash_end(a: EnemyAttack, long_dash: bool, at: Vector2, end: Vector2, range_px: float) -> bool:
	return long_dash and a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 \
		and a.data.kind == EnemyAttackData.Kind.SLAM and end.distance_to(at) <= range_px


## 잔매로 바꿀 공격 (바꿀 것 없으면 null): 쉬는 중이고 이어치기 중이 아닐 때만, 고리가 있으면 jab, 없으면 원래 공격.
static func want_attack(a: EnemyAttack, jab: EnemyAttackData, base: EnemyAttackData, has_guard: bool) -> EnemyAttackData:
	if jab == null or base == null or a.state != EnemyAttack.State.READY or a.is_chaining():
		return null
	var want := jab if has_guard else base
	return want if a.data != want and (a.data == jab or a.data == base or a.data == jab.follow_up) else null
