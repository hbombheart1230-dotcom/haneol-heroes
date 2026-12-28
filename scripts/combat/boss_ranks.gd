class_name BossRanks
extends RefCounted
## 대장전 대형 (사용자 12-29 "적전술로 해결하란거 였자나", 12-28 "아직도 중장들 너무 뭉치고"): 대장이 나와 있으면 큰 몸 모두가 자리와 역할을 받는다. 값은 CommanderSpacingData "대장전 대형".
## 까닭 (BossCoverTally 12-29): 대장전에서 덮인 때의 대부분은 걷는 중이고 몸 간격 규칙(타원)이 깨져 있었다. 안 덮일 자리는 거의 늘 있는데
##   무사·중장·방패는 자리가 아예 없었고, 치러 들어가는 적장은 영웅에게 곧장 와서 앞에 선 대장과 겹쳤다.
##   자리: 대장 방향이 한가운데. 양옆으로 그려진 몸끼리 안 겹치는 첫 각을 찾는다 — 큰 대장일수록 옆이 저절로 더 벌어진다. 옆이 모자라면 멀리, 그래도 없으면 대장 위아래로.
##   역할: 방패 = 대장 바로 옆, 칼 = 그 바깥, 쏘는·돕는 적 = 더 먼 옆 뒤 (대장 바로 뒤에는 안 선다).
##   차례: 쉬는 동안·대장이 큰 기술을 예고하는 동안은 제자리에서 자세를 잡고, 칠 때는 제 각 그대로 다가선다 (go_in).
## 물러날 길: 자리는 대장 쪽에서 rank_reach도 안 — 등 뒤는 늘 빈다. 대장은 비키지 않고 졸병은 그대로.

const EVERY := 0.1  ## 자리를 다시 재는 사이 (초). 옆과 차례는 CommanderFormation.SLOT_KEEP마다.

## 적 번호 → 영웅에서 본 자리 (px).
static var _places := {}
static var _order: Array = []  ## [적, 쪽(±1), 시작 각(도), 거리]
static var _at := -INF


static func reset() -> void:
	_places = {}
	_order = []
	_at = -INF


## 대장전 대형을 쓸 때인가: 켜져 있고 대장이 있다.
static func on(members: Array[Enemy]) -> bool:
	return CommanderSpacing.data().rank_on and TellTurn.data().on and boss_of(members) != null


static func boss_of(members: Array[Enemy]) -> Enemy:
	for e in members:
		if is_instance_valid(e) and e.data.is_boss:
			return e
	return null


## 자리를 받는 큰 몸: 걸을 수 있고 대형 구성원·기마 달리기가 아니다 (CommanderFormation.takes_slot과 같되 무사·중장·방패도).
static func takes(e: Enemy) -> bool:
	return CommanderSpacing.gives_way(e) and e.attack != null and e.formation == null and e.move_speed > 1.0 and GallopRun.data_of(e) == null


## 0 방패 · 1 칼 · 2 쏘는·돕는 적.
static func role(e: Enemy) -> int:
	if CommanderFormation.keeps_range(e):
		return 2
	return 0 if EnemyTraits.active(e).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.SHIELD_FRONT) else 1


## 옆과 차례 나누기: 지금 서 있는 쪽 그대로, 양옆 수가 하나 넘게 다르면 대장 바로 옆의 적이 건너간다.
static func deal(bodies: Array[Enemy], hero: Player) -> void:
	_order = []
	_at = -INF
	var boss := boss_of(bodies)
	if boss == null or hero == null:
		return
	var d := CommanderSpacing.data()
	var axis := axis_of(boss, hero)
	var ring := CommanderEngage.ring_of(hero, CommanderMoves.data())
	var list := bodies.filter(takes)
	list.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var x := axis.angle_to(a.global_position - hero.global_position)
		var y := axis.angle_to(b.global_position - hero.global_position)
		return x < y or (x == y and a._seed_id() < b._seed_id()))
	var left := left_count(list.map(func(e: Enemy) -> float: return axis.angle_to(e.global_position - hero.global_position)))
	for i in list.size():
		var e: Enemy = list[i]
		var r := role(e)
		var near := absf(i - (left - 0.5))  # 대장에게서 몇 번째
		_order.append([e, -1.0 if i < left else 1.0, d.rank_back_deg if r == 2 else 0.0, maxf(CommanderFormation.back_dist(e, ring), ring + d.rank_back) if r == 2 else ring, r * 100.0 + near])
	_order.sort_custom(func(a: Array, b: Array) -> bool: return a[4] < b[4])


## 순수: 왼쪽(음의 각)에 설 수. 각은 작은 것부터. 양쪽 차이는 하나까지.
static func left_count(angles: Array) -> int:
	var n := angles.size()
	@warning_ignore("integer_division")
	return clampi(angles.filter(func(a: float) -> bool: return a < 0.0).size(), n / 2, n - n / 2)


static func axis_of(boss: Enemy, hero: Node2D) -> Vector2:
	var off := CommanderFormation.ahead(boss) - hero.global_position
	return off.normalized() if off.length() > 40.0 else CommanderFormation._front


## 이 큰 몸의 지금 자리 (영웅에서), 없으면 INF.
static func place_of(e: Enemy, hero: Node2D) -> Vector2:
	var now := FightSense.now()
	if now - _at >= EVERY or now < _at:
		_at = now
		_measure(hero)
	return _places.get(e.get_instance_id(), Vector2.INF)


static func _measure(hero: Node2D) -> void:
	_places = {}
	var boss := boss_of(CommanderFormation.members)
	if boss == null:
		return
	var d := CommanderSpacing.data()
	var sp := boss.get_parent() as EnemySpawner
	var at := hero.global_position
	var open := func(q: Vector2) -> bool: return sp == null or sp.bounded(at + q).distance_to(at + q) < 20.0
	var who: Array[Enemy] = []
	var asks: Array = []
	for o: Array in _order:
		if not is_instance_valid(o[0]):
			continue
		var e: Enemy = o[0]
		if not e.health.is_dead():
			who.append(e)
			asks.append([body_of(e), o[1], o[2], o[3]])
	var out := places(CommanderFormation.ahead(boss) - at, axis_of(boss, hero), body_of(boss), asks, CommanderFormation._half, d, open, d.rank_aside if BossHush.big_tell(boss) else d.rank_room)
	for i in who.size():
		if out[i] != Vector2.INF:
			_places[who[i].get_instance_id()] = out[i]


static func body_of(e: Enemy) -> Vector2:
	var b := CommanderSpacing.drawn(e)
	return Vector2(b.x, b.y)


## 순수: 자리들 (영웅에서, asks 차례). boss·axis = 대장 자리·방향, body = 그려진 몸 (너비, 키), asks = [몸, 쪽, 시작 각(도), 거리]. 설 곳이 없으면 INF.
static func places(boss: Vector2, axis: Vector2, boss_body: Vector2, asks: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float = d.rank_room) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var taken: Array = [[boss, boss_body, d.gap_y_boss]]
	for a: Array in asks:
		var q := _find(axis, a, float(a[1]), taken, half, d, open, room)
		if q == Vector2.INF:
			q = _find(axis, a, -float(a[1]), taken, half, d, open, room)  # 이쪽에는 설 곳이 없다: 반대쪽
		if q == Vector2.INF:  # 옆이 모두 모자란다: 대장 위나 아래 (영웅에게서 먼 쪽)
			var y := (boss_body.y + (a[0] as Vector2).y) * 0.5 * d.gap_y_boss * room
			var far := boss + Vector2(0.0, y if boss.y >= 0.0 else -y)
			if clear(far, a[0], taken, d, room) and open.call(far) and CommanderFormation.fit(far, half, d.view_pad).distance_to(far) < 1.0:
				q = far
		out.append(q)
		if q != Vector2.INF:
			taken.append([q, a[0], d.gap_y])
	return out


static func _find(axis: Vector2, a: Array, side: float, taken: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float) -> Vector2:
	for far in 3:
		var r := float(a[3]) + far * d.rank_far
		var deg := float(a[2])
		while deg <= d.rank_reach:
			var q := CommanderFormation.fit(axis.rotated(deg_to_rad(deg) * side) * r, half, d.view_pad)
			if clear(q, a[0], taken, d, room) and open.call(q):
				return q
			deg += 6.0
	return Vector2.INF


## 순수: 자리 q의 몸이 taken [자리, 몸, 세로 몫]의 어느 몸과도 그려진 몸 타원 × room 밖인가.
static func clear(q: Vector2, body: Vector2, taken: Array, d: CommanderSpacingData, room: float) -> bool:
	for t: Array in taken:
		var o: Vector2 = t[1]
		var gap := Vector2((body.x + o.x) * 0.5 * d.gap_x, (body.y + o.y) * 0.5 * float(t[2])) * room
		if ((q - (t[0] as Vector2)) / gap).length() < 1.0:
			return false
	return true


## 치러 들어가는 걸음: 영웅에게 곧장이 아니라 제 자리의 각으로 닿는 데까지. 대장이 큰 기술을 예고하면 제자리. 대장전이 아니면 chase 그대로.
static func go_in(e: Enemy, p: Player, chase: Vector2, speed: float) -> Vector2:
	var at := place_of(e, p) if CommanderFormation.has_slot(e, p) else Vector2.INF
	if at == Vector2.INF or e.attack == null or on(CommanderFormation.members) == false:
		return chase
	var d := CommanderSpacing.data()
	var me := e.global_position - p.global_position
	if BossHush.keep_dist(e) > 0.0:
		return CommanderFormation.walk_dir(me, at, speed, d)
	var reach := e.attack.data.trigger_range * d.rank_in
	if at.length() > reach:
		var boss := boss_of(CommanderFormation.members)
		at = CommanderFormation.beside(at.normalized() * reach, CommanderFormation.ahead(boss) - p.global_position, CommanderFormation.gap_of(e, boss), CommanderFormation._half, d.view_pad)
		if at.length() > e.attack.data.trigger_range * 0.97:
			return chase  # 대장이 가까워 비킨 자리에서는 안 닿는다: 예전대로 (못 치고 구경하지 않게)
	var v := CommanderFormation.walk_dir(me, at, speed, d)
	return v if v.length() > speed * 0.3 or me.length() <= e.attack.data.trigger_range else chase


## 적장이 아닌 큰 몸 (무사·중장·방패)의 대장전 걸음 (TellTurn.step): 쉬거나 기다리는 동안 제자리, 칠 때가 되면 제 각으로.
static func step(e: Enemy, p: Player, chase: Vector2, speed: float) -> Vector2:
	if not on(CommanderFormation.members) or not takes(e) or not CommanderFormation.has_slot(e, p) or place_of(e, p) == Vector2.INF:
		return chase
	if e.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(e) != Vector2.INF or (e.brain and e.brain.sweep_left > 0.0):
		return chase
	var a := e.attack
	var ready := a.state == EnemyAttack.State.READY and a.cooldown_left() <= CommanderMoves.data().engage_lead and not TellTurn.waiting(e) and not (e.brain and e.brain.on_ring)
	return go_in(e, p, chase, speed) if ready else CommanderFormation.walk(e, p, speed)


## 떠돌이 졸병: 대장전에서 큰 몸이 곧 칠 때 (clear_lead초 안) 그 그림 앞에 서 있으면 옆으로 비켜 선다. 수·공격은 그대로.
static func make_way(e: Enemy, v: Vector2, speed: float) -> Vector2:
	if not on(CommanderFormation.members):
		return v
	var d := CommanderSpacing.data()
	var out := v
	for o in CommanderFormation.bodies:
		if not is_instance_valid(o) or o.attack == null or o.attack.state != EnemyAttack.State.WINDUP or CommanderSpacing.strike_in(o.attack) > d.clear_lead:
			continue
		out += CommanderFormation.part_push(e.global_position - o.global_position, CommanderFormation.gap_of(e, o) * d.clear_k, e._seed_id() < o._seed_id()) * d.part_push * speed
	return out.limit_length(maxf(speed * d.part_run, v.length())) if out != v else v
