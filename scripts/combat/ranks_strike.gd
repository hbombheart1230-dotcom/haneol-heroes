class_name RanksStrike
extends RefCounted
## 대장전에서 치러 들어가는 자리 (BossRanks.go_in, 37 독립 읽기): 영웅에게 닿으면서 대장 그림에 안 겹치는 자리 가운데 가장 가까운 곳.
## 까닭: 제 각 그대로만 다가서면 큰 대장 곁의 영웅에게는 그 각에서 안 닿아 앞에서 서성였다 (64번 중 해적 두목 50번, 개구리 38번).
## 여유는 하나 (rank_strike): 고르는 자리도, 가는 길도, 벌어지는 힘도 이 배율로 본다 — 자리에 선 몸을 다시 밀어내지 않게.
## 물러날 길 (대장 등 쪽)에는 안 선다. 그런 자리가 없으면 (영웅이 큰 대장 품 안) INF: 제자리에서 기다리다가, 오래 못 닿으면 하나만 곧장 들어간다 (press).

const GOING := &"rank_going"  ## 치러 들어가는 중 (이때까지) · 고른 자리 (영웅에서)
const KEEP := 0.1  ## 자리를 다시 고르는 사이 (초). 몸마다 다른 틱에 고른다.


const LATE := &"rank_late"  ## [칠 때가 됐는데 안 닿기 시작한 시각, 마지막으로 본 시각]
const PRESS := &"rank_press"  ## 곧장 들어가는 중 (이때까지)
static var _press_id := 0
static var _picked := -INF  ## 마지막으로 누군가 자리를 고른 시각


static func reset() -> void:
	_press_id = 0
	_picked = -INF


## 곧장 들어가는 중인가: 대장과는 발 자리 타원만 지킨다 (BossRanks.parting).
static func pressing(e: Enemy) -> bool:
	return FightSense.now() < float(e.get_meta(PRESS, 0.0))


## 칠 때가 됐는데 rank_give_up초 못 닿았으면 곧장 들어간다. 한 번에 하나: 앞선 하나가 치고 나올 때까지 나머지는 기다린다.
static func press(e: Enemy, p: Node2D) -> bool:
	var d := CommanderSpacing.data()
	var a := e.attack
	var now := FightSense.now()
	if d.rank_give_up <= 0.0 or a.state != EnemyAttack.State.READY or a.cooldown_left() > 0.0 or (not pressing(e) and e.global_position.distance_to(p.global_position) <= a.data.trigger_range):
		e.remove_meta(LATE)
		return false
	var m: Array = e.get_meta(LATE, [now, now])
	if now < float(m[1]) or now - float(m[1]) > 0.6:  # 표를 놓았다 다시 받는 사이 (rank_retry)는 이어 센다
		m = [now, now]
	m[1] = now
	e.set_meta(LATE, m)
	if now - float(m[0]) < d.rank_give_up:
		return false
	var o: Enemy = instance_from_id(_press_id) if is_instance_id_valid(_press_id) else null
	if o and o != e and not o.health.is_dead() and (pressing(o) or (o.attack.state != EnemyAttack.State.READY and o.has_meta(PRESS))):
		return false
	_press_id = e.get_instance_id()
	e.set_meta(PRESS, now + 0.3)
	return true


## 칠 자리로 떠날 때인가: 쉬는 시간이 걸어갈 시간 안으로 남았다.
static func leaves(e: Enemy, p: Node2D, speed: float) -> bool:
	var d := CommanderSpacing.data()
	var left := maxf(e.global_position.distance_to(p.global_position) - e.attack.data.trigger_range * d.rank_in, 0.0)
	return e.attack.cooldown_left() <= CommanderMoves.data().engage_lead + minf(left / maxf(speed, 1.0) * d.early(e.difficulty_mode), d.rank_early_max)


## 차례를 기다리는 몸이 이미 닿는 자리에 서 있나 (자리로 되돌아갔다 다시 오느라 차례를 놓치지 않게).
static func stays(e: Enemy, p: Node2D) -> bool:
	return CommanderSpacing.data().stay(e.difficulty_mode) and e.attack.state == EnemyAttack.State.READY and e.attack.cooldown_left() <= 0.0 and BossHush.keep_dist(e) <= 0.0 \
		and e.global_position.distance_to(p.global_position) <= e.attack.data.trigger_range * CommanderSpacing.data().rank_tip and not CommanderFormation.crowded(e, 1.0)


## 치러 들어가는 중인가 (벌어지는 힘이 rank_strike까지만).
static func going(e: Enemy) -> bool:
	return FightSense.now() < float((e.get_meta(GOING, [0.0]) as Array)[0])


## 이 몸이 대장 그림에서 둘 여유 (치러 가거나 호위 자리에 서는 중이면 좁게).
static func room_of(e: Enemy) -> float:
	var d := CommanderSpacing.data()
	return d.rank_strike if going(e) or BossEscortWalk.beside_now(e) else d.rank_push


## 치러 갈 자리 (영웅에서), 없으면 INF. KEEP초마다 다시 고르고, 고른 자리는 조금 더 좋아 보이는 데가 있어도 지킨다.
static func spot_for(e: Enemy, p: Node2D, boss: Enemy, reach: float = e.attack.data.trigger_range) -> Vector2:
	var now := FightSense.now()
	var m: Array = e.get_meta(GOING, [])
	if m.size() > 1 and now >= float(m[2]) and now - float(m[2]) < (KEEP * 3.0 if _picked == now else KEEP):  # 한 틱에 하나씩 고른다 (셈이 한 틱에 몰리지 않게)
		if m[1] != Vector2.INF:
			m[0] = now + 0.3
		return m[1]
	_picked = now
	var old: Vector2 = m[1] if m.size() > 1 and now < float(m[0]) else Vector2.INF
	var others: Array = []
	for o in CommanderFormation.bodies:
		if is_instance_valid(o) and o != e and o != boss and o.velocity.length() < 30.0:
			others.append([o.global_position - p.global_position, DrawnApart.body_of(o)])
	var at := spot(e.global_position - p.global_position, CommanderFormation.ahead(boss) - p.global_position, BossRanks.axis_of(boss, p),
		DrawnApart.body_of(e), DrawnApart.body_of(boss), reach, others, BossRanks.open_of(e, p), old, CommanderSpacing.data())
	e.set_meta(GOING, [now + 0.3 if at != Vector2.INF else 0.0, at, now])
	return at


## 순수: 닿는 자리들 (거리의 rank_in·rank_tip배 둘레) 가운데 걷는 길이 가장 짧은 곳. 대장 그림 밖 rank_strike배, 대장 쪽 reach_deg + rank_lean 안, open인 데만. 서 있는 다른 큰 몸을 덮는 자리는 꺼린다.
static func spot(me: Vector2, boss: Vector2, axis: Vector2, mine: Vector3, body: Vector3, reach: float, others: Array, open: Callable, old: Vector2, d: CommanderSpacingData) -> Vector2:
	var best := Vector2.INF
	var least := INF
	var wide := minf(DrawnApart.reach_deg(body, d) + d.rank_lean, d.rank_reach + d.big_max)
	var step := wide * 2.0 / ceilf(wide / 3.0)
	var low := DrawnApart.foot(mine, body)
	var gap := DrawnApart.box(mine, body)
	var mid := RanksPath.center(boss, mine, body)
	var dirs := PackedVector2Array()  # 두 둘레가 같은 각들을 쓴다
	var deg := -wide
	while deg <= wide + 0.01:
		dirs.append(axis.rotated(deg_to_rad(deg)) * reach)
		deg += step
	for k: float in [d.rank_in, d.rank_tip]:
		for u in dirs:
			var q := u * k
			if DrawnApart.worst((q - boss + low) / gap) < d.rank_strike:
				continue
			if me.distance_to(q) >= least:  # 걷는 길만으로 이미 더 멀다
				continue
			var cost := me.distance_to(q) + absf(me.angle_to(q)) * 60.0  # 영웅을 돌아가는 길은 더 멀다
			if cost < least:
				cost += 0.0 if RanksPath.clear(me, q, mid, gap) else 150.0
			if old != Vector2.INF:
				cost += minf(old.distance_to(q), 60.0)
			if cost >= least:
				continue
			for o: Array in others:
				if DrawnApart.apart(q - (o[0] as Vector2), mine, o[1]) < 1.0:
					cost += 200.0
			if cost < least and open.call(q):
				least = cost
				best = q
	return best

