class_name CommanderEngage
extends RefCounted
## 적장 붙기 차례 (사용자 12-21 20.18 폰: "달라붙어 뚜드려 맞으러 들어오지, 칼질이 없으니까").
##   붙는 까닭 = 칠 때: 공격이 곧(engage_lead초 안) 나갈 때만 차례(붙기 표)를 받아 들어오고, 예고를 시작하면 표를 놓는다.
##   평소(쿨 중·표 없음)엔 영웅 칼 거리 + ring_margin 둘레를 돈다 (한두 걸음 밖). 치고 나면 engage_rest초 다시 못 받아 빠진다.
##   여럿이면 표는 하나: 하나만 붙고 나머지는 둘레를 돈다. 대장은 표를 먼저 가져간다 (12-09 '적장은 치명적').
## 영웅은 묶지 않는다 (pin-lock 없음): 적장 쪽 걸음만 바꾼다. 쏘는 적장·대형·기마·우두머리 내닫기·틀 걸음은 그대로.
## 둘레 안이어도 제 공격 사거리에 닿고 쿨이 끝났으면 그대로 친다 (EnemyAttack.tick이 먼저 돈다 — 공격을 막지 않는다).
## 영웅이 먼저 붙으면 (기술 쉬는 중) 맞고 서 있지 않고 한 걸음 물러난다 (_back). 평타는 표(CommanderBasic)에 줄이 있는 적장만 (12-22, 12-21 '기술만'은 풀림).
## 맞아 멈춤(개별 히트스톱) 동안에도 쉬는 시계는 간다 (tick_frozen): 칼 안 시간의 10~18%가 멈춤이었다 (12-21 탐침).

## 표 [쥔 적 (instance id, 0 = 비었음), 받은 시각, 받을 때의 예고 번호]. 둘째 표는 대장전 대형의 대장 것 (37): 표가 하나면 대장이 쥔 동안
## 정예가 자리에 서 있기만 해 덜 쳤다. 예고가 겹치는 것은 CommanderTurn·TellTurn이, 몸이 겹치는 것은 BossRanks가 막는다.
static var _tickets: Array = [[0, -INF, -1], [0, -INF, -1]]
## 적별: 다시 표를 받을 수 있는 시각 · 도는 쪽.
const REST := &"engage_rest_until"
const SIDE := &"engage_side"
## 다시 물러설 수 있는 시각.
const BACK_NEXT := &"engage_back_next"

## 시험·시뮬 셈: "grant" 표 받음 · "strike" 표 쥐고 예고 시작 · "timeout" 못 치고 놓음 · "ring" 둘레 돈 틱 · "back" 영웅이 붙어 물러난 걸음.
static var counts := {}


static func reset() -> void:
	_tickets = [[0, -INF, -1], [0, -INF, -1]]
	counts.clear()
	CommanderFormation.reset()


static func _count(k: String) -> void:
	counts[k] = int(counts.get(k, 0)) + 1


static func holder() -> int:
	return _tickets[1][0] if _tickets[1][0] != 0 else _tickets[0][0]


## 이 적이 표를 쥐고 있나.
static func has_ticket(e: Enemy) -> bool:
	return _tickets.any(func(t: Array) -> bool: return t[0] == e.get_instance_id())


static func _ranks() -> bool:
	return BossRanks.on(CommanderFormation.members)


static func _ticket(e: Enemy) -> Array:
	return _tickets[int(e.data.is_boss and _ranks())]


## 이 적의 걸음을 붙기 차례가 맡나: 칼로 치는 적장이고 다른 특별한 걸음 중이 아님.
static func applies(e: Enemy) -> bool:
	var a := e.attack
	if a == null or a.is_shoot() or e.formation != null or e.data == null or e.data.preferred_range > 0.0 or CommanderMovesActs.own_speed(e) <= 1.0:  # 못 걷는 적장 (고정 거대형)
		return false
	if GallopRun.data_of(e) != null or e.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(e) != Vector2.INF:
		return false
	return not (e.brain and e.brain.sweep_left > 0.0)


## 쏘는·돕는 적장이 뒷줄 자리를 지킬 때인가 (특별한 걸음 중이 아님).
static func keeps_row(e: Enemy) -> bool:
	return CommanderFormation.takes_slot(e) and CommanderFormation.keeps_range(e) and not e.has_meta(BossFrameStep.STEP) \
		and BossChaseDash.velocity_of(e) == Vector2.INF and not (e.brain and e.brain.sweep_left > 0.0)


## 지금 치러 들어가는 중인가 (붙기 차례를 쥠).
static func going_in(e: Enemy) -> bool:
	return _ticket(e)[0] == e.get_instance_id()


## 표 놓기 (기절·조용함·죽음, CommanderMovesActs.drop_all).
static func drop(e: Enemy) -> void:
	for t: Array in _tickets:
		if t[0] == e.get_instance_id():
			t[0] = 0


## CommanderMovesActs.tick 끝 (다른 행동이 걸음을 안 바꿨을 때). chase를 바꿔 돌려준다.
static func steer(e: Enemy, p: Player, d: CommanderMovesData, chase: Vector2, now: float) -> Vector2:
	var pair := BossEscortWalk.velocity_of(e)  # 대장과 호위가 나란히 서고 비켜서는 걸음이 대형·붙기 차례보다 먼저 (33)
	if pair != Vector2.INF:
		var had := _ticket(e)
		if had[0] == e.get_instance_id() and e.attack.windup_serial != had[2]:
			_release(e, now, d, "strike")
		drop(e)
		return pair
	if not d.engage_on or not applies(e):
		drop(e)
		if d.engage_on and keeps_row(e) and CommanderFormation.has_slot(e, p):  # 쏘는·돕는 적장: 뒷줄 제자리
			return CommanderFormation.walk(e, p, maxf(chase.length(), CommanderMovesActs.own_speed(e)))
		return chase
	var a := e.attack
	if a.basic and a.basic.stays():  # 대장 평타가 남았거나 광폭: 물러나지도 돌지도 않는다
		drop(e)
		return chase
	var me := e.get_instance_id()
	var t := _ticket(e)
	if t[0] == me:
		if a.windup_serial != t[2]:
			_release(e, now, d, "strike")  # 쳤다 → 빠진다
		elif now - t[1] > d.engage_max + (d.stale_extra if RanksStrike.pressing(e) else 0.0):  # 곧장 들어가는 중이면 조금 더
			_release(e, now, d, "timeout")  # 못 닿음 (영웅이 내닫아 멀어짐 등)
		else:
			return BossRanks.go_in(e, p, chase, CommanderMovesActs.own_speed(e))  # 들어간다 (대장전은 제 자리의 각으로)
	var ready := a.state == EnemyAttack.State.READY and (a.cooldown_left() <= d.engage_lead or (_ranks() and RanksStrike.leaves(e, p, CommanderMovesActs.own_speed(e)))) and now >= float(e.get_meta(REST, -INF))
	if ready and not RiderStance.holds_back(e) and _can_take(e, now, d):
		t[0] = me
		t[1] = now
		t[2] = a.windup_serial
		_count("grant")
		return BossRanks.go_in(e, p, chase, CommanderMovesActs.own_speed(e))
	var back := _back(e, p, d, now)
	if back != Vector2.INF:
		return back
	_count("ring")
	if CommanderFormation.has_slot(e, p):  # 적장이 둘 이상: 둘레를 도는 대신 제자리로 (12-25)
		return CommanderFormation.walk(e, p, CommanderMovesActs.own_speed(e))
	if not e.has_meta(SIDE):
		e.set_meta(SIDE, 1.0 if e._seed_id() % 2 == 0 else -1.0)
	var dir := ring_dir(e.global_position, p.global_position, RiderStance.ring(e, ring_of(p, d)), d.ring_band, float(e.get_meta(SIDE)), 0.0 if e.data.stance else d.orbit_k)
	return dir * maxf(chase.length(), CommanderMovesActs.own_speed(e))


## 영웅이 먼저 붙으면 물러남: 기술 쉬는 중(표 없음)에 영웅 칼 안이면 바깥·옆으로 한 걸음 (back_px를 step_time에, back_cooldown마다).
## 걸음은 CommanderMovesActs.STEP으로 (A 피하기와 같은 길). 걸음 속도, 안 물러나면 INF.
static func _back(e: Enemy, p: Player, d: CommanderMovesData, now: float) -> Vector2:
	if d.back_px <= 0.0 or e.data.stance or now < float(e.get_meta(BACK_NEXT, -INF)):
		return Vector2.INF
	var reach := CommanderMovesActs.hero_reach(p)
	var off := e.global_position - p.global_position
	if off.length() > (reach if reach > 0.0 else d.ring_default):
		return Vector2.INF
	var out := off.normalized() if off.length_squared() > 1.0 else Vector2.RIGHT
	var dir := CommanderMovesActs.side_step(out, d.back_side_deg, e._seed_id() + int(now * 10.0))
	var v := dir * (d.back_px / maxf(d.step_time, 0.05))
	e.set_meta(CommanderMovesActs.STEP, [now + d.step_time, v])
	e.set_meta(BACK_NEXT, now + d.back_cooldown)
	_count("back")
	return v


## 맞아 멈춘 동안 (EnemyHalt.tick_freeze): 붙기 차례 + 적장이면 공격 쉬는 시계만 흐른다 (몸·예고는 멈춘 그대로).
static func tick_frozen(e: Enemy, delta: float) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.READY or a._cooldown <= 0.0 or not CommanderMoves.handles(e):
		return
	var d := CommanderMoves.data()
	if d.engage_on and d.freeze_clock:
		a._cooldown = maxf(a._cooldown - delta, 0.0)


static func _release(e: Enemy, now: float, d: CommanderMovesData, why: String) -> void:
	_ticket(e)[0] = 0
	e.set_meta(REST, now + (d.engage_rest if why == "strike" or not _ranks() else CommanderSpacing.data().rank_retry))  # 대장전: 자리에 못 닿아 놓은 것은 금방 다시
	_count(why)


## 표가 비었나 (쥔 적이 사라졌거나 오래 쥐고 있으면 빈 것으로). 대장은 정예·중장에게서 뺏는다.
static func _can_take(e: Enemy, now: float, d: CommanderMovesData) -> bool:
	var t := _ticket(e)
	if t[0] == 0:
		return true
	var h := instance_from_id(t[0]) as Enemy
	if h == null or not is_instance_valid(h) or (h.health != null and h.health.is_dead()) or now - t[1] > d.engage_max + d.stale_extra:
		t[0] = 0
		return true
	if e.data.is_boss and not h.data.is_boss:
		return true
	return false


## 둘레 거리: 영웅 칼 거리(칼이 없으면 ring_default) + ring_margin.
static func ring_of(p: Player, d: CommanderMovesData) -> float:
	var reach := CommanderMovesActs.hero_reach(p)
	return (reach if reach > 0.0 else d.ring_default) + d.ring_margin


## 순수: 둘레 ring ± band 밖이면 다가가고, 안쪽이면 바깥으로, 둘레 위면 side 쪽으로 orbit_k 빠르기로 돈다.
static func ring_dir(me: Vector2, hero: Vector2, ring: float, band: float, side: float, orbit_k: float) -> Vector2:
	var off := me - hero
	if off.length_squared() < 1.0:
		off = Vector2.RIGHT
	var dist := off.length()
	var out := off / dist
	if dist > ring + band:
		return -out
	if dist < ring - band:
		return out
	return out.orthogonal() * side * orbit_k
