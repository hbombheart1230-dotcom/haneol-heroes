class_name GrowthCounters
extends RefCounted
## 영웅 성장에 맞서는 적 버릇 넷 (EnemyTraitData LATE_STRIKE·PUNISH_CHARGE·DASH_END·GUARD_BREAK). EnemyTraits.adjust가 켜진 성질마다
## 공격 중이 아닐 때 부른다. 체력·피해·예고 길이는 그대로 — 언제·어디를 치는지만 바뀐다. 켬은 성질 데이터(min_level·normal_from_wave).
## 판단은 순수 함수(want_*)로 나눠 시험에서 직접 부른다.

## 끝 자리 내려치기: 긴 내닫기를 본 뒤 이 초 안에 내려앉았을 때만 친다.
const LANDED_WINDOW := 0.3


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	match t.kind:
		EnemyTraitData.Kind.LATE_STRIKE:
			e.attack.late_hold = t.late_hold
		EnemyTraitData.Kind.PUNISH_CHARGE:
			if CommanderMoves.handles(e):
				return  # 적장: 적장 행동 D(기 모으기 끊기)가 맡음 — 한 번만, 반응·티 뒤
			if CommanderBrain.sees(e, &"see_charge", FightSense.charging(p)):  # 적장은 사람 반응 뒤에만 (그 밖은 그대로)
				var hurried := e.attack.state == EnemyAttack.State.READY and e.attack._cooldown > t.punish_wait
				e.attack.hurry(t.punish_wait)
				if hurried:
					e.set_meta(&"ctr_tag", &"punish")  # 맞은 기록: 재촉이 실제로 당겼을 때만 반격 버릇 표시 (동작 같음)
		EnemyTraitData.Kind.DASH_END:  # 긴 내닫기가 내려앉은 자리에 바로 내려치기 (예측하지 않음: 내닫기는 겨눔 보정·첫 적에서 멈춤으로 휜다)
			if FightSense.long_dash(p):
				e.set_meta(&"long_dash_seen", FightSense.now())
				CommanderBrain.react_left(e, &"see_dash")  # 적장: 내닫기를 처음 본 시각
				return
			if not e.has_meta(&"long_dash_seen") or p.is_dashing():
				return
			var seen: float = e.get_meta(&"long_dash_seen")
			var window := LANDED_WINDOW + CommanderBrain.late_by(e, &"see_dash", seen)  # 적장: 내려앉을 때 남은 반응만큼 더
			var wait := CommanderBrain.react_left(e, &"see_dash")  # 적장은 사람 반응 뒤에만 (0 = 읽음, -1 = 놓침, 그 밖은 늘 0)
			if wait > 0.0 and FightSense.now() - seen <= window:
				return  # 아직 반응 중: 내려앉은 자리 기억한 채 기다림
			ShotTurns.landing = e  # 내려앉은 자리를 노린 쏘기는 쏘기 묶음 차례 밖 (이 갈래 안에서만)
			var held := wait == 0.0 and FightSense.now() - seen <= window and TellTurn.holds(e)
			ShotTurns.landing = null
			if held:
				return  # 예고 차례만 기다리는 중: 내려앉은 자리를 기억한 채 (독립 검토)
			e.remove_meta(&"long_dash_seen")
			e.remove_meta(&"see_dash")
			if wait != 0.0 or FightSense.now() - seen > window:  # 바빴던 사이 내려앉은 건 늦게 치지 않는다
				return
			e.attack.shot_lead_k = 0.0  # 끝 자리는 그 자리 그대로 (내닫기 끝 미끄럼으로 앞질러 겨누지 않게, 다음 틱 성질이 되돌림)
			ShotTurns.landing = e
			var open := shot_gates_open(e)
			ShotTurns.landing = null
			if not open:  # 끝 자리 겨누기도 대형 박자·시작 문 한 곳(예고 상한·박자·큰 한 방)을 지킨다 — 근접도 (12-20: 예전엔 사격만)
				return
			ShotTurns.landing = e
			if not CommanderSpacing.holds(e) and want_dash_end(e.attack, true, e.global_position, p.global_position, t.dash_end_range, t.dash_end_kinds, t.dash_end_shoot) and e.attack.begin_windup(e.global_position, p):
				e.set_meta(&"ctr_tag", &"dash_end")  # 맞은 기록: 반격 버릇 표시
				EnemyActions.on_windup(e)  # 예고 소리·함께 터질 표시 (tick 밖에서 시작해 Enemy가 못 본다)
			ShotTurns.landing = null
		EnemyTraitData.Kind.GUARD_BREAK:
			var g := p.get_node_or_null("Guard") as PlayerGuard
			if not e.has_meta(&"base_attack"):  # 원래 공격 (움직임 버릇의 공격일 수도 있다, EnemySetup)
				e.set_meta(&"base_attack", e.attack.data)
			var d := want_attack(e.attack, t.jab, e.get_meta(&"base_attack") as EnemyAttackData, g != null and g.remaining() > 0)
			if d:
				AttackSwap.to(e.attack, d)  # 같은 공격 연속 금지 문 (잔매는 졸병이라 공격 하나 — 문은 지나되 막을 것 없음)


## 끝 자리 내려치기를 지금 걸지: 긴 내닫기가 막 끝남, 쉬는 중이 아님, 자기 공격 꼴이 kinds 중 하나(shoot이면 사격도), 내려앉은 자리가 range 안.
static func want_dash_end(a: EnemyAttack, long_dash: bool, at: Vector2, end: Vector2, range_px: float, kinds: PackedInt32Array = PackedInt32Array([0]), shoot: bool = false) -> bool:
	return long_dash and a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 		and (kinds.has(int(a.data.kind)) or (shoot and a.is_shoot())) and end.distance_to(at) <= range_px


## 틱 밖에서 시작해도 되는지: 대형 구성원 아님(줄 박자대로) + 평소 시작 문 한 곳 (EnemyAttackPhase.gates_open).
static func shot_gates_open(e: Enemy) -> bool:
	return e.formation == null and EnemyAttackPhase.gates_open(e.attack, e.global_position)


## 잔매로 바꿀 공격 (바꿀 것 없으면 null): 쉬는 중이고 이어치기 중이 아닐 때만, 고리가 있으면 jab, 없으면 원래 공격.
static func want_attack(a: EnemyAttack, jab: EnemyAttackData, base: EnemyAttackData, has_guard: bool) -> EnemyAttackData:
	if jab == null or base == null or a.state != EnemyAttack.State.READY or a.is_chaining():
		return null
	var want := jab if has_guard else base
	return want if a.data != want and (a.data == jab or a.data == base or a.data == jab.follow_up) else null
