class_name FoeHuntControl
extends RefCounted
## 적장 사냥의 제어 기술 (묶기·끌기·밀기) 두 조건 (메인 12-27). 사냥에서는 뽑기의 '제어 하나까지'가 풀려 있어 (BossDraw) 여기서 지킨다.
##   1. 한 대장이 제어 기술을 잇따라 쓰지 않는다: 사이에 다른 기술이 하나 이상 (칼질은 기술로 안 친다).
##   2. 대장이 둘이면 한쪽의 제어가 걸리는 동안 (예고부터 영웅이 풀릴 때까지) 다른 쪽은 제어·큰 기술을 시작하지 않는다.
## 이미 시작한 이어치기와 맞아서 털어 내는 밀치기 (Brace)는 새 기술이 아니라 그대로. 본편은 그대로 (FoeHunt.on()일 때만).

const WAS := &"hunt_was_control"  # 바로 앞 기술이 제어였나 (EnemyAttack)


## 순수: 제어 기술인가 — 이어치기 사슬 어디든 묶기·끌기·밀기·디버프가 있으면.
static func is_control(d: EnemyAttackData) -> bool:
	var x := d
	for i in 8:
		if x == null:
			return false
		if "control" in x.draw_tags or x.debuff != null or BossEscort.controls(x):
			return true
		x = x.follow_up
	return false


## 순수: 다른 대장의 제어 동안 시작하면 안 되는 기술 — 제어이거나 사슬 어디든 큰 한 방.
static func heavy(d: EnemyAttackData) -> bool:
	return is_control(d) or BigHit.is_big(d) or BossHush.chain_has_big(d)


## 새 기술의 예고가 시작됐다 (EnemyAttackPhase.begin, 이어치기 다음 타는 빼고).
static func note(a: EnemyAttack) -> void:
	if FoeHunt.on() and not CommanderBasic.is_basic(a.data):
		a.set_meta(WAS, is_control(a.data))


static func was_control(a: EnemyAttack) -> bool:
	return FoeHunt.on() and a != null and bool(a.get_meta(WAS, false))


## 고를 수 있는 공격 (BossPatternPicker.next_of): 바로 앞이 제어였으면 제어를 뺀다. 제어뿐이면 그대로 (서서 멈추지 않게).
static func pool(a: EnemyAttack) -> Array:
	if not was_control(a):
		return a.patterns
	var rest: Array = a.patterns.filter(func(d: EnemyAttackData) -> bool: return not is_control(d))
	return rest if not rest.is_empty() else a.patterns


## 대장 e가 지금 고른 기술의 예고를 미뤄야 하나 (EnemyAttack.big_defer). 쓸 수 있는 다른 기술이 있으면 그것으로 바꾸고 이 틱만 쉰다.
static func defers(e: Enemy) -> bool:
	if not FoeHunt.on() or e == null or e.attack == null or e.attack.data == null or e.data == null or not e.data.is_boss:
		return false
	var a := e.attack
	var locked := a.has_meta(BossBigBeat.LOCK)
	if not locked and was_control(a) and is_control(a.data):  # 고르기 밖에서 끼운 것 (버릇 읽기 등)
		var d := a.pick_next(a._last_dist)
		if d == null or is_control(d):
			return false
		AttackSwap.restore(a, d)
		return true
	if not heavy(a.data) or not mate_holds(e):
		return false
	if not locked:
		var light: Array = a.patterns.filter(func(d: EnemyAttackData) -> bool: return not heavy(d) and not AttackSwap.blocked(a, d))
		if not light.is_empty():
			AttackSwap.to(a, BossPatternPicker.pick(light, a.last_kind, a._last_dist, FightRng.f(), a.used_at, a.age))
	return true


## 다른 대장의 제어가 지금 걸리는 중인가: 그 예고·치기·회복, 또는 영웅이 아직 묶이거나 끌리는 동안.
static func mate_holds(e: Enemy) -> bool:
	var mates := BossTurns.others(e)
	if mates.is_empty():
		return false
	var p := MetaRef.valid(e.target) as Player
	if p and p.cc_guard and (p.cc_guard.rooted() or p.cc_guard.pulling()):
		return true
	for o in mates:
		if BossDebuff.quiet(o):
			return true
		var a := o.attack
		if a and is_control(a.data) and (a.state != EnemyAttack.State.READY or BossHush._chain_gap(a, BossHush.DATA)):
			return true
	return false
