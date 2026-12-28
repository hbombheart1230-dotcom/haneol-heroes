class_name BossRanks
extends RefCounted
## 대장전 대형 (사용자 12-29 "적전술로 해결하란거 였자나", 12-28 "아직도 중장들 너무 뭉치고"): 대장이 나와 있으면 큰 몸 모두가 자리와 역할을 받는다. 값은 CommanderSpacingData "대장전 대형".
## 까닭 (BossCoverTally 12-29): 대장전에서 덮인 때의 대부분은 걷는 중이고 몸 간격 규칙(타원)이 깨져 있었다. 안 덮일 자리는 거의 늘 있는데
##   무사·중장·방패는 자리가 아예 없었고, 치러 들어가는 적장은 영웅에게 곧장 와서 앞에 선 대장과 겹쳤다.
##   자리: 대장 방향이 한가운데. 양옆으로 그려진 몸끼리 안 겹치는 첫 각을 찾는다 — 큰 대장일수록 옆이 저절로 더 벌어진다. 옆이 모자라면 멀리.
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
		_order.append([e, -1.0 if i < left else 1.0, d.rank_back_deg if r == 2 else d.rank_side_deg, maxf(CommanderFormation.back_dist(e, ring), ring + d.rank_back) if r == 2 else ring, r * 100.0 + near])
	_order.sort_custom(func(a: Array, b: Array) -> bool: return a[4] < b[4])


## 순수: 왼쪽(음의 각)에 설 수. 각은 작은 것부터. 양쪽 차이는 하나까지.
static func left_count(angles: Array) -> int:
	var n := angles.size()
	@warning_ignore("integer_division")
	return clampi(angles.filter(func(a: float) -> bool: return a < 0.0).size(), n / 2, n - n / 2)


## 따라붙는 내닫기(예고 중이거나 내닫는 중)·옆걸음의 대장이 내려설 자리, 아니면 INF: 옆 적장이 미리 길을 튼다 (12-29 재기: 겹침의 절반 가까이가 대장이 내닫아 온 순간 시작됐다).
static func landing(boss: Enemy) -> Vector2:
	if boss.has_meta(BossFrameStep.STEP):
		var s: Dictionary = boss.get_meta(BossFrameStep.STEP)
		return boss.global_position + (s["dir"] as Vector2) * float(s["left"])
	var c := MetaRef.live(boss, BossChaseDash.META) as BossChaseDash
	if c == null or not c.busy():
		return Vector2.INF
	return boss.global_position + c.dir * (c._left if c.state == BossChaseDash.State.DASH else c.travel)


## 대장의 옆걸음·물러나기: 내려설 자리에 다른 큰 몸이 있으면 rank_turn도 안에서 가장 덜 겹치는 쪽으로 튼다 (거리·빠르기 그대로, 12-29 재기: 뒤로 물러나 옆 적장 위에 서던 것).
static func open_dir(boss: Enemy, dir: Vector2, px: float) -> Vector2:
	var d := CommanderSpacing.data()
	if not d.rank_on or not boss.data.is_boss or not boss.is_inside_tree() or not TellTurn.data().on:
		return dir
	var others := CommanderSpacing.bigs(boss.get_tree()).filter(func(o: Enemy) -> bool: return o != boss and o.global_position.distance_to(boss.global_position) < 900.0)
	if others.is_empty():
		return dir
	var sp := boss.get_parent() as EnemySpawner
	var best := dir
	var most := -1.0
	for i in 9:
		var deg := d.rank_turn * ceilf(i * 0.5) / 4.0 * (1.0 if i % 2 == 0 else -1.0)
		var u := dir.rotated(deg_to_rad(deg))
		var at := boss.global_position + u * px
		if i > 0 and ((sp and sp.bounded(at).distance_to(at) > 20.0) or FightSense.on_screen(sp, at, d.view_pad) == 0):
			continue
		var k := 1.0
		for o: Enemy in others:
			k = minf(k, apart(at - o.global_position, body_of(boss), body_of(o)))
		if k > most + 0.02:
			most = k
			best = u
		if k >= 1.0:
			break
	return best


static func axis_of(boss: Enemy, hero: Node2D) -> Vector2:
	var off := CommanderFormation.ahead(boss) - hero.global_position
	return off.normalized() if off.length() > 160.0 or CommanderFormation._front == Vector2.ZERO else CommanderFormation._front  # 영웅이 대장에게 붙어 돌면 방향이 휙휙 바뀐다: 천천히 도는 앞 방향으로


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
	var cam := hero.get_viewport().get_camera_2d()
	var mid := cam.get_screen_center_position() - at if cam else Vector2.ZERO  # 화면 한가운데 (영웅에서): 전장 끝에서는 영웅이 가운데가 아니다
	var lim := CommanderFormation._half - Vector2.ONE * d.view_pad * 0.7
	var open := func(q: Vector2) -> bool: return absf(q.x - mid.x) <= lim.x and absf(q.y - mid.y) <= lim.y and (sp == null or sp.bounded(at + q).distance_to(at + q) < 20.0)
	var show := BossBreak.broken(boss)  # 무너진 대장: 물러서 대장을 앞으로 내보인다
	var who: Array[Enemy] = []
	var rows: Array[Array] = []
	var asks: Array = []
	for o: Array in _order:
		if not is_instance_valid(o[0]):
			continue
		var e: Enemy = o[0]
		if not e.health.is_dead():
			who.append(e)
			rows.append(o)
			asks.append([body_of(e), o[1], o[2], float(o[3]) + (d.rank_far if show else 0.0)])
	var out := places(CommanderFormation.ahead(boss) - at, axis_of(boss, hero), body_of(boss), asks, CommanderFormation._half, d, open, d.rank_aside if show or BossHush.big_tell(boss) else d.rank_room)
	for i in who.size():
		if out[i] != Vector2.INF:
			rows[i][1] = 1.0 if axis_of(boss, hero).cross(out[i]) >= 0.0 else -1.0  # 건너간 쪽을 지킨다 (좌우로 오가지 않게)
			_places[who[i].get_instance_id()] = out[i]


## 그려진 몸 (너비, 키, 발 자리).
static func body_of(e: Enemy) -> Vector3:
	return CommanderSpacing.drawn(e)


## 순수: 두 그림이 떨어진 정도 (1 이상 = 작은 쪽이 거의 안 덮임). 그림의 가운데끼리, 네모로 잰다:
## 발 자리 타원으로는 큰 대장 (쓰시마 해적 두목 398×696)의 머리 뒤나 비스듬한 옆에 선 작은 몸이 통째로 가려지는데도 떨어진 것으로 셌다 (12-29 재기).
static func apart(off: Vector2, a: Vector3, b: Vector3) -> float:
	var q := (off + Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))) / box(a, b)
	return maxf(absf(q.x), absf(q.y))


## 가운데끼리 이만큼 떨어지면 된다: 반 너비·반 키 합에서 작은 몸의 조금 (over_x·over_y)은 겹쳐도 봐준다.
static func box(a: Vector3, b: Vector3) -> Vector2:
	var d := CommanderSpacing.data()
	return Vector2((a.x + b.x) * 0.5 - minf(a.x, b.x) * d.over_x, (a.y + b.y) * 0.5 - minf(a.y, b.y) * d.over_y)


## 순수: 겹쳤으면 가장 짧게 빠지는 쪽 (0~1), 아니면 ZERO.
static func push(off: Vector2, a: Vector3, b: Vector3, tie: bool) -> Vector2:
	var room := CommanderSpacing.data().rank_push
	var k := apart(off, a, b) / room
	if k >= 1.0:
		return Vector2.ZERO
	var gap := box(a, b) * room
	var c := off + Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))
	var side := signf(c.x) if absf(c.x) > 4.0 else (1.0 if tie else -1.0)
	var out := Vector2(side, 0.0) if gap.x - absf(c.x) <= gap.y - absf(c.y) else Vector2(0.0, 1.0 if c.y >= 0.0 else -1.0)
	return out * clampf(1.3 - k, 0.3, 1.0)


## 벌어지는 쪽: 대장에게서 벗어나는 것이 먼저 — 다른 적장에게 밀려 대장 쪽으로 되돌아가지 않게 (둘 사이에 끼어 서 있던 것, 12-29 재기).
static func parting(e: Enemy) -> Vector2:
	var from_boss := Vector2.ZERO
	var out := Vector2.ZERO
	for o in CommanderFormation.bodies:
		if o == e or not is_instance_valid(o) or not o.is_inside_tree():
			continue
		var tie := e._seed_id() < o._seed_id()
		var v := push(e.global_position - CommanderFormation.ahead(o), body_of(e), body_of(o), tie)
		if not o.data.is_boss:
			out += v
			continue
		var at := CommanderFormation.ahead(o)
		if v == Vector2.ZERO and landing(o) != Vector2.INF:  # 내닫는 대장: 지금 있는 데서도 비킨다
			at = o.global_position
			v = push(e.global_position - at, body_of(e), body_of(o), tie)
		if v != Vector2.ZERO:
			from_boss += way_out(e, e.global_position - at, body_of(o)) * v.length()
	if from_boss != Vector2.ZERO:
		var n := from_boss.normalized()
		out -= n * minf(out.dot(n), 0.0)
	return from_boss + out


## 대장 그림에서 빠지는 네 쪽 가운데 가장 가까운 열린 쪽. 벽에 막힌 쪽은 버리고 화면 밖으로 나가는 쪽은 꺼린다
## (대장이 전장 가장자리에 서면 벽 쪽으로 밀려 끼어 있던 것, 12-29 재기).
static func way_out(e: Enemy, off: Vector2, boss: Vector3) -> Vector2:
	var a := body_of(e)
	var gap := box(a, boss) * CommanderSpacing.data().rank_push
	var c := off + Vector2(0.0, (a.z - a.y * 0.5) - (boss.z - boss.y * 0.5))
	var sp := e.get_parent() as EnemySpawner
	var best := Vector2(signf(c.x) if c.x != 0.0 else 1.0, 0.0)
	var least := INF
	for u: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var far := maxf(gap.x - u.x * c.x if u.y == 0.0 else gap.y - u.y * c.y, 0.0)
		var to := e.global_position + u * far
		if sp and sp.bounded(to).distance_to(to) > 15.0:
			continue
		var cost := far + (150.0 if FightSense.on_screen(sp, to, 20.0) == 0 else 0.0)
		if cost < least:
			least = cost
			best = u
	return best


## 자리 at (영웅에서)이 대장 그림에 덮이면 제 쪽으로 돌거나 멀어진 가장 가까운 자리.
static func beside(e: Enemy, boss: Enemy, at: Vector2, p: Node2D, room: float) -> Vector2:
	var a := body_of(e)
	var b := body_of(boss)
	var shift := Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))
	return CommanderFormation.beside(at, CommanderFormation.ahead(boss) - p.global_position - shift, box(a, b) * (1.03 + room), CommanderFormation._half, CommanderSpacing.data().view_pad, true)


## 순수: 자리들 (영웅에서, asks 차례). boss·axis = 대장 자리·방향, body = 그려진 몸 (너비, 키, 발 자리), asks = [몸, 쪽, 시작 각(도), 거리]. 다 막히면 가장 덜 덮이는 자리, 화면 안에 하나도 없으면 INF.
static func places(boss: Vector2, axis: Vector2, boss_body: Vector3, asks: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float = d.rank_room) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var taken: Array = [[boss, boss_body]]
	for a: Array in asks:
		var q := _find(axis, a, float(a[1]), taken, half, d, open, room)
		if q[1] < room:
			var r := _find(axis, a, -float(a[1]), taken, half, d, open, room)  # 이쪽에는 설 곳이 없다: 반대쪽
			q = r if r[1] > q[1] else q  # 어디에도 없으면 가장 덜 덮이는 자리
		out.append(q[0])
		if q[0] != Vector2.INF:
			taken.append([q[0], a[0]])
	return out


static func _find(axis: Vector2, a: Array, side: float, taken: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float) -> Array:
	var best := [Vector2.INF, -1.0]
	for far in 3:
		var r := float(a[3]) + far * d.rank_far
		var deg := float(a[2])
		while deg <= d.rank_reach:
			var q := CommanderFormation.fit(axis.rotated(deg_to_rad(deg) * side) * r, half, d.view_pad)
			var k := room if taken.is_empty() else INF
			for t: Array in taken:
				k = minf(k, apart(q - (t[0] as Vector2), a[0], t[1]))
			if k > float(best[1]) and open.call(q):
				best = [q, k]
				if k >= room:
					return best
			deg += 6.0
	return best


const CROWD := &"rank_crowd_at"
const HOLD := &"rank_hold"


## 제자리 걸음: 닿으면 멈춰 서서 영웅을 본다 (계속 걸으면 대형으로 안 읽힌다, 12-29 재기). 자리가 rank_keep px 넘게 달아나거나 대장·옆과 겹치게 되면 다시 걷는다.
static func walk(e: Enemy, p: Player, at: Vector2, speed: float) -> Vector2:
	var d := CommanderSpacing.data()
	var me := e.global_position - p.global_position
	var left := me.distance_to(at)
	var held := e.has_meta(HOLD)
	var near := d.rank_keep if held else d.rank_near
	var room := 1.0
	var boss := boss_of(CommanderFormation.members)
	if BossBreak.broken(boss):  # 무너진 대장: 옆으로 물러나 선다
		near = INF
		room = d.rank_aside
	elif boss.attack and boss.attack.state == EnemyAttack.State.WINDUP:  # 대장이 예고하는 동안: 더 걷지 않고 서서 노려본다
		near = maxf(near, d.rank_stare)
	if left < near and not CommanderFormation.crowded(e, room) and (near <= d.rank_keep or FightSense.on_screen(e.get_parent() as EnemySpawner, e.global_position, 20.0) != 0):
		if not held:
			e.set_meta(HOLD, true)
		return Vector2.ZERO
	if held:
		e.remove_meta(HOLD)
	var v := CommanderFormation.walk_dir(me, at, speed, d)
	return v * 0.3 if CommanderFormation.crowded(e, 0.9) else v  # 겹쳤으면 가장 짧게 빠지는 것이 먼저 (CommanderFormation.part)


## 치러 들어가는 걸음: 영웅에게 곧장이 아니라 제 자리의 각으로 닿는 데까지. 대장이 큰 기술을 예고하면 제자리. 대장전이 아니면 chase 그대로.
static func go_in(e: Enemy, p: Player, chase: Vector2, speed: float) -> Vector2:
	var at := place_of(e, p) if CommanderFormation.has_slot(e, p) else Vector2.INF
	if at == Vector2.INF or e.attack == null or on(CommanderFormation.members) == false:
		return chase
	var d := CommanderSpacing.data()
	var me := e.global_position - p.global_position
	if BossHush.keep_dist(e) > 0.0:
		return walk(e, p, at, speed)
	var reach := e.attack.data.trigger_range * d.rank_in
	if at.length() > reach:
		var boss := boss_of(CommanderFormation.members)
		at = beside(e, boss, at.normalized() * reach, p, 0.0)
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


## 대장의 걸음 (CommanderMoves.tick): 걷다가 제 그림이 큰 몸과 겹치면 옆으로 비껴 걷는다 — 치는 중이거나 맞아 멎은 몸은 스스로 못 비킨다. 내닫기·공격은 그대로.
static func skirt(boss: Enemy, v: Vector2, speed: float) -> Vector2:
	if not boss.data.is_boss or not on(CommanderFormation.members) or speed <= 1.0 or v.length() > speed * 1.6:
		return v
	var out := Vector2.ZERO
	for o in CommanderFormation.bodies:
		if is_instance_valid(o) and o != boss:
			out += push(boss.global_position - o.global_position, body_of(boss), body_of(o), boss._seed_id() < o._seed_id())
	return (v + out * speed).limit_length(maxf(speed, v.length())) if out != Vector2.ZERO else v


## 다른 큰 몸과 겹친 채로는 새 예고를 시작하지 않는다 (먼저 벌어진다, 길어야 rank_wait초). 적장은 CommanderTurn, 무사·중장·방패는 TellTurn이 묻는다.
static func crowd_wait(e: Enemy) -> bool:
	if not on(CommanderFormation.members) or not CommanderFormation.crowded(e, 0.95):
		e.remove_meta(CROWD)
		return false
	var now := FightSense.now()
	if not e.has_meta(CROWD):
		e.set_meta(CROWD, now)
	return now - float(e.get_meta(CROWD)) < CommanderSpacing.data().rank_wait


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
