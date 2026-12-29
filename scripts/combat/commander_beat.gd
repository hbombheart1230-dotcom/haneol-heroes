class_name CommanderBeat
extends RefCounted
## 적장 큰 공격 예고의 박자 (사용자 12-09 승인, 적장 위협 고치기 2·4). EnemyActions.on_windup이 부른다.
##   늦게 치기: 큰 공격(CommanderKit.BIG) 가운데 late_share만큼은 고리가 다 찬 뒤 late_hold초 더 숨 고르고 친다
##     (고리 다 차자마자 내닫는 버릇에 맞섬). 성질 LATE_STRIKE가 있는 적은 그 성질이 매 프레임 덮는다.
##   졸병 함께 치기: 큰 공격 예고가 뜨면 영웅 둘레 준비된 졸병 join_count마리가 같은 박자에 친다
##     (졸병 예고를 적장 남은 예고 길이로 늘려 같이 떨어지게 — 적장이 홀로 치던 것, 겹침 10~29%).
## 우두머리는 해당 없음 (CommanderKit.tier_of).

## 큰 공격을 친 뒤 (EnemyActions.on_attack_result): 피했고 피한 자리 이어치기가 붙어 있으면, 영웅의 피하기 무적이
## 풀리고 read_after_invuln초 뒤에 떨어지게 이어치기 예고 시작을 미룬다 (예고는 그대로 다 보임 — 읽으면 피할 수 있다).
static func on_result(e: Enemy, r: EnemyAttack.Result) -> void:
	if e.attack and e.attack.data:
		CommanderTurn.note_own(e)
	if e.attack and e.attack.data.kit_no_read:
		e.attack.hold(e.attack.data.recovery)  # 휘청해 회복이 끊겨도 숨 고르는 동안은 재촉받지 않는다 (hurry는 쉼만 줄인다)
	if r != EnemyAttack.Result.HIT:
		wait_read(e)


## 피한 자리 이어치기의 예고를 피하기 무적 뒤로 미룬다.
static func wait_read(e: Enemy) -> void:
	if e.attack == null or CommanderKit.tier_of(e) == CommanderKit.Tier.NONE:
		return
	var a := e.attack
	var f := a.data.follow_up
	var p := MetaRef.valid(e.target) as Player
	if f == null or not f.has_meta(CommanderKit.READ) or p == null:
		return
	a._cooldown = read_wait(a._cooldown, p.skill_invuln_left(), f.windup, CommanderKit.data().read_after_invuln)


## 순수 로직: 이어치기 예고 시작까지 기다릴 초 — 무적이 끝나고 after초 뒤에 떨어지게 (원래 틈보다 짧게는 안 함).
static func read_wait(gap: float, invuln_left: float, windup: float, after: float) -> float:
	return maxf(gap, invuln_left + after - windup)


## 늦게 치기를 걸어 둔 적 (다음 예고에서 풀기).
const LATE := &"beat_late_set"


static func on_windup(e: Enemy) -> void:
	if e.attack:
		TellTurn.started(e)
	if CommanderKit.tier_of(e) == CommanderKit.Tier.NONE or e.attack == null:
		return
	var d := CommanderKit.data()
	var big := e.attack.data.has_meta(CommanderKit.BIG) and not e.attack.is_shoot()
	_late(e, d, big)
	if big and d.join_on:
		join(e, d)


static func _late(e: Enemy, d: CommanderThreatData, big: bool) -> void:
	if not d.two_speed_on:
		return
	var a := e.attack
	if EnemyTraits.active(e).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.LATE_STRIKE):
		return  # 늦게 치기 성질이 있는 정예는 그 성질대로 (독립 검토)
	if big and late_roll(e._seed_id(), a.windup_serial, d.late_share):
		a.late_hold = d.late_hold
		e.set_meta(LATE, true)
	elif e.has_meta(LATE):
		a.late_hold = 0.0
		e.remove_meta(LATE)


## 순수 로직: 이번 예고(serial)를 늦게 칠까 — 적마다 다른 고정 차례 (시뮬레이션이 실행마다 같게).
static func late_roll(seed_id: int, serial: int, share: float) -> bool:
	return float(posmod(seed_id * 7 + serial * 3, 10)) < share * 10.0


## 둘레 졸병을 같은 박자에.
static func join(e: Enemy, d: CommanderThreatData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null or not e.is_inside_tree():
		return
	var left := e.attack.windup_left() + e.attack.late_hold
	TellTurn.joining = true  # 일부러 함께 치는 협공: 졸병 차례(TellTurn)는 묻지 않는다
	var picks := pick(EnemySteer.peers(e.get_tree()), p.global_position, d)
	TellTurn.joining = false
	for o: Enemy in picks:
		if EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
			break  # 동시 예고 4 상한은 함께 치기도 지킨다 (한산 셋 싸움 세종 5, 12-13)
		var a := o.attack
		if not a.begin_windup(o.global_position, p):
			continue
		if left > a._timer:  # 같은 박자에 떨어지게: 졸병 고리를 적장 남은 예고 길이로 (더 읽기 쉬워짐)
			a._timer = left
			a._windup_total = left
		EnemyActions.on_windup(o)


## 함께 칠 졸병: 살아 있고, 멈춤·기절이 아니고, 준비(쉬는 시간 join_cooldown_slack 안)이고,
## 영웅이 닿는 거리 × join_range_mult 안. 가까운 순 join_count마리.
static func pick(peers: Array, hero: Vector2, d: CommanderThreatData) -> Array[Enemy]:
	var cands: Array[Enemy] = []
	for n in peers:
		var o := n as Enemy
		if o == null or not is_instance_valid(o) or not can_join(o, hero, d):
			continue
		cands.append(o)
	cands.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(hero) < y.global_position.distance_squared_to(hero))
	return cands.slice(0, maxi(d.join_count, 0))


static func can_join(o: Enemy, hero: Vector2, d: CommanderThreatData) -> bool:
	if o.data == null or o.data.is_boss or o.data.is_elite or o.data.boss_feel or o.attack == null:
		return false
	if o.health == null or o.health.is_dead() or o.is_frozen() or o.is_stunned() or SpawnEntry.rising(o) or TroopFlinch.flinching(o):
		return false
	var a := o.attack
	if a.state != EnemyAttack.State.READY or a.is_chaining() or a.cooldown_left() > d.join_cooldown_slack:
		return false
	if o.formation != null or (a.start_check.is_valid() and not bool(a.start_check.call(o.global_position))) 			or (a.beat_hold.is_valid() and bool(a.beat_hold.call())) or (a.hush_hold.is_valid() and bool(a.hush_hold.call())):
		return false  # 대형·북 박자·우두머리 큰 한 방 동안은 그 규칙대로 (독립 검토)
	return o.global_position.distance_to(hero) <= a.data.trigger_range * d.join_range_mult
