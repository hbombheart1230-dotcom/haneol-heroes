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
static var _job := {}  ## 재는 중인 한 바퀴 (_begin): 한 틱에 rank_batch마리씩만 잰다
static var _tick := -INF


static func reset() -> void:
	_places = {}
	_order = []
	_at = -INF
	_job = {}
	RanksStrike.reset()


## 대장전 대형을 쓸 때인가: 켜져 있고 대장이 있다.
static func on(members: Array[Enemy]) -> bool:
	return CommanderSpacing.data().rank_on and TellTurn.data().on and boss_of(members) != null


static func boss_of(members: Array[Enemy]) -> Enemy:
	if is_same(members, CommanderFormation.members):  # 이번 시각의 목록: 찾아 둔 대장 (지워졌으면 아래에서 다시 찾는다)
		if not CommanderFormation.led:
			return null
		if is_instance_valid(CommanderFormation.lead):
			return CommanderFormation.lead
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
		_order.append([e, -1.0 if i < left else 1.0, d.rank_back_deg if r == 2 else d.rank_side_deg, back_row(e, ring) if r == 2 else ring, r * 100.0 + near])
	_order.sort_custom(func(a: Array, b: Array) -> bool: return a[4] < b[4])


## 뒷줄 거리: 앞줄보다 rank_back 뒤, 다만 쥔 공격이 닿는 데까지만 (멀면 자리에 서서 못 친다: 북잡이 사거리 210).
static func back_row(e: Enemy, ring: float) -> float:
	var d := CommanderSpacing.data()
	return maxf(CommanderFormation.back_dist(e, ring), minf(ring + d.rank_back, e.attack.data.trigger_range - d.sway_px - 10.0))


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
	var hero := MetaRef.valid(boss.target) as Node2D
	var best := dir
	var most := -1.0
	for i in 9:
		var deg := d.rank_turn * ceilf(i * 0.5) / 4.0 * (1.0 if i % 2 == 0 else -1.0)
		var u := dir.rotated(deg_to_rad(deg))
		var at := boss.global_position + u * px
		if i > 0 and ((sp and sp.bounded(at).distance_to(at) > 20.0) or FightSense.on_screen(sp, at, d.view_pad) == 0):
			continue
		if i > 0 and hero and dir.dot(boss.global_position - hero.global_position) > 0.0 and at.distance_to(hero.global_position) < boss.global_position.distance_to(hero.global_position):
			continue  # 물러나는 걸음이 영웅 쪽으로 꺾이지 않게
		var k := 1.0
		for o: Enemy in others:
			k = minf(k, DrawnApart.apart(at - o.global_position, DrawnApart.body_of(boss), DrawnApart.body_of(o)))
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
	if now != _tick:
		_tick = now
		if _job.is_empty() and (now - _at >= EVERY or now < _at):
			var first := _at == -INF  # 새로 나눈 뒤 첫 바퀴는 한 번에 (자리 없는 틱이 없게)
			_at = now
			_begin(hero)
			_advance(hero, 99 if first and _places.is_empty() else CommanderSpacing.data().rank_batch)
		elif not _job.is_empty():
			_advance(hero, CommanderSpacing.data().rank_batch)
	return _places.get(e.get_instance_id(), Vector2.INF)


static func _measure(hero: Node2D) -> void:
	_places = {}
	_begin(hero)
	_advance(hero, 99)


## 자리를 다시 재는 한 바퀴를 연다.
static func _begin(hero: Node2D) -> void:
	_job = {}
	var boss := boss_of(CommanderFormation.members)
	if boss == null or hero == null:
		_places = {}
		return
	var ids := _order.map(func(o: Array) -> int: return o[0].get_instance_id() if is_instance_valid(o[0]) else 0)
	for k: int in _places.keys():
		if not k in ids:
			_places.erase(k)
	_job = {"i": 0, "order": _order, "taken": []}


## n마리의 자리를 잰다. 앞에서 정한 자리 (taken)는 대장 자리와 함께 바퀴 끝까지 이어진다.
static func _advance(hero: Node2D, n: int) -> void:
	var boss := boss_of(CommanderFormation.members)
	if _job.is_empty() or boss == null or hero == null or not is_same(_job["order"], _order):
		_job = {}
		return
	var d := CommanderSpacing.data()
	var at := hero.global_position
	var show := BossBreak.broken(boss)  # 무너진 대장: 물러서 대장을 앞으로 내보인다
	var axis := axis_of(boss, hero)
	var taken: Array = _job["taken"]
	if taken.is_empty():
		taken.append([CommanderFormation.ahead(boss) - at, DrawnApart.body_of(boss)])
	var room := d.rank_aside if show or BossHush.big_tell(boss) else d.rank_room
	while int(_job["i"]) < _order.size() and n > 0:
		var o: Array = _order[int(_job["i"])]
		_job["i"] = int(_job["i"]) + 1
		if not is_instance_valid(o[0]):
			continue
		var e: Enemy = o[0]
		if e.health.is_dead():
			continue
		n -= 1
		var ask := [DrawnApart.body_of(e), o[1], o[2], float(o[3]) + (d.rank_far if show else 0.0), INF if show or role(e) != 2 else float(o[3])]
		var q := DrawnApart.place(axis, ask, taken, CommanderFormation._half, d, open_of(e, hero), room)
		if q == Vector2.INF:
			_places.erase(e.get_instance_id())
			continue
		o[1] = 1.0 if axis.cross(q) >= 0.0 else -1.0  # 건너간 쪽을 지킨다 (좌우로 오가지 않게)
		_places[e.get_instance_id()] = q
	if int(_job["i"]) >= _order.size():
		_job = {}


## 영웅에서 본 자리가 화면 안이고 전장 안인가.
static func open_of(e: Enemy, hero: Node2D) -> Callable:
	var at := hero.global_position
	var sp := e.get_parent() as EnemySpawner
	var cam := hero.get_viewport().get_camera_2d()
	var mid := cam.get_screen_center_position() - at if cam else Vector2.ZERO  # 화면 한가운데 (영웅에서): 전장 끝에서는 영웅이 가운데가 아니다
	var lim := CommanderFormation._half - Vector2.ONE * CommanderSpacing.data().view_pad * 0.7
	return func(q: Vector2) -> bool: return absf(q.x - mid.x) <= lim.x and absf(q.y - mid.y) <= lim.y and (sp == null or sp.bounded(at + q).distance_to(at + q) < 20.0)


## 벌어지는 쪽: 대장에게서 벗어나는 것이 먼저 — 다른 적장에게 밀려 대장 쪽으로 되돌아가지 않게 (둘 사이에 끼어 서 있던 것, 12-29 재기).
static func parting(e: Enemy) -> Vector2:
	var from_boss := Vector2.ZERO
	var out := Vector2.ZERO
	var me := e.global_position
	var mine := DrawnApart.body_of(e)
	var id := e._seed_id()
	var push := CommanderSpacing.data().rank_push
	var cut := pow(CommanderFormation.clear_px * push, 2.0)
	for o in CommanderFormation.bodies:
		if o == e or not is_instance_valid(o) or not o.is_inside_tree():
			continue
		if not o.data.is_boss:  # 대장이 아니면 ahead는 선 자리
			if me.distance_squared_to(o.global_position) <= cut:
				out += DrawnApart.push(me - o.global_position, mine, DrawnApart.body_of(o), id < o._seed_id(), push)
			continue
		var tie := id < o._seed_id()
		if RanksStrike.pressing(e):  # 오래 못 닿아 곧장 들어가는 하나: 예전 사이 (발 자리 타원)만
			from_boss += CommanderFormation.part_push(me - CommanderFormation.ahead(o), CommanderFormation.gap_of(e, o), tie)
			continue
		var at := CommanderFormation.ahead(o)
		var body := DrawnApart.body_of(o)
		var room := RanksStrike.room_of(e)
		var v := DrawnApart.push(me - at, mine, body, tie, room)
		if v == Vector2.ZERO and landing(o) != Vector2.INF:  # 내닫는 대장: 지금 있는 데서도 비킨다
			at = o.global_position
			v = DrawnApart.push(me - at, mine, body, tie, room)
		if v != Vector2.ZERO:
			from_boss += DrawnApart.way_out(e, me - at, body) * v.length()
	if from_boss != Vector2.ZERO:
		var n := from_boss.normalized()
		out -= n * minf(out.dot(n), 0.0)
	return from_boss + out


## 자리 at (영웅에서)이 대장 그림에 덮이면 제 쪽으로 돌거나 멀어진 가장 가까운 자리.
static func beside(e: Enemy, boss: Enemy, at: Vector2, p: Node2D, room: float) -> Vector2:
	var a := DrawnApart.body_of(e)
	var b := DrawnApart.body_of(boss)
	var shift := Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))
	return CommanderFormation.beside(at, CommanderFormation.ahead(boss) - p.global_position - shift, DrawnApart.box(a, b) * (1.03 + room), CommanderFormation._half, CommanderSpacing.data().view_pad, true, DrawnApart.reach_deg(b, CommanderSpacing.data()))


const CROWD := &"rank_crowd_at"
const HOLD := &"rank_hold"


## 제자리 걸음 (화면 밖이면 자리까지 마저, 밖에 오래 있었으면 OffscreenCatchup만큼 빨리): 닿으면 멈춰 서서 영웅을 본다 (계속 걸으면 대형으로 안 읽힌다, 12-29 재기). 자리가 rank_keep px 넘게 달아나거나 대장·옆과 겹치게 되면 다시 걷는다.
static func walk(e: Enemy, p: Player, at: Vector2, speed: float) -> Vector2:
	var d := CommanderSpacing.data()
	var me := e.global_position - p.global_position
	var left := me.distance_to(at)
	var held := e.has_meta(HOLD)
	var short := role(e) == 2 and e.attack.state == EnemyAttack.State.READY and e.attack.cooldown_left() <= 0.0 and me.length() > e.attack.data.trigger_range  # 쏘는·돕는 적장은 붙는 길이 따로 없다: 칠 때인데 안 닿으면 자리로 마저 간다
	var near := d.rank_keep if held and not short else d.rank_near
	var room := 1.0
	var boss := boss_of(CommanderFormation.members)
	if BossBreak.broken(boss):  # 무너진 대장: 옆으로 물러나 선다
		near = INF
		room = d.rank_aside
	elif boss.attack and boss.attack.state == EnemyAttack.State.WINDUP:  # 대장이 예고하는 동안: 더 걷지 않고 서서 노려본다
		near = maxf(near, d.rank_stare)
	var gap := CommanderFormation.nearest(e, maxf(room, 0.9))  # 가장 가까운 그림까지 (겹쳤나를 두 번 묻지 않게)
	if left < near and gap >= room and (left < d.rank_near or FightSense.on_screen(e.get_parent() as EnemySpawner, e.global_position, d.view_pad * 0.7) != 0):
		if not held:
			e.set_meta(HOLD, true)
		return Vector2.ZERO
	if held:
		e.remove_meta(HOLD)
	var v := _way(e, p, at, speed * OffscreenCatchup.mult(e))
	return v * 0.3 if gap < 0.9 else v  # 겹쳤으면 가장 짧게 빠지는 것이 먼저 (CommanderFormation.part)


## 자리 at (영웅에서)으로 가는 걸음: 영웅도 대장 그림도 뚫지 않고 둘러 간다 (RanksPath).
static func _way(e: Enemy, p: Player, at: Vector2, speed: float) -> Vector2:
	var d := CommanderSpacing.data()
	var boss := boss_of(CommanderFormation.members)
	var me := e.global_position - p.global_position
	var mine := DrawnApart.body_of(e)
	var body := DrawnApart.body_of(boss)
	var lead := CommanderFormation.ahead(boss)
	var via := RanksPath.along(e, p, at, clampf(DrawnApart.apart(at - lead + p.global_position, mine, body) - 0.005, 0.9, RanksStrike.room_of(e) + 0.005), mine, body, lead)  # 밀려나는 테두리 (parting) 바로 밖으로 돈다
	var v := CommanderFormation.walk_dir(me, at, speed, d) if via == at and not RanksStrike.going(e) else (via - me).normalized() * speed * (clampf(me.distance_to(at) / 20.0, 0.0, 1.0) if via == at else 1.0) * (d.run_mult if me.distance_to(at) > d.run_from else 1.0)
	var id := e._seed_id()
	var far := CommanderFormation.clear_px * maxf(d.rank_push, 1.0)
	for o in CommanderFormation.bodies:  # 다른 큰 몸: 서 있으면 둘러 가고, 걸어오면 한쪽(씨앗이 작은 쪽)이 먼저 지나가게 늦춘다
		if o == e or o == boss or not is_instance_valid(o):
			continue
		var off := e.global_position - o.global_position
		var pace := o.velocity.length()
		if off.length() > far + (v.length() + pace) * d.rank_look and not o.data.is_boss:  # look초 안에 안 닿는다
			continue
		if pace < 30.0:
			v = DrawnApart.around(off, p.global_position + via - o.global_position, v, mine, DrawnApart.body_of(o), d.rank_look)
		elif id > o._seed_id() and DrawnApart.meets(off, v - o.velocity, mine, DrawnApart.body_of(o), d.rank_look):
			return v * d.rank_yield
	return v


## 치러 들어가는 걸음: 영웅에게 곧장이 아니라 닿으면서 대장과 안 겹치는 자리로 (RanksStrike). 대장이 큰 기술을 예고하면 제자리. 대장전이 아니면 chase 그대로.
static func go_in(e: Enemy, p: Player, chase: Vector2, speed: float) -> Vector2:
	if e.attack == null or not on(CommanderFormation.members) or not CommanderFormation.has_slot(e, p):
		return chase
	var at := place_of(e, p)
	if at == Vector2.INF:
		return chase
	var trigger := e.attack.data.trigger_range
	if BossHush.keep_dist(e) > 0.0:
		return walk(e, p, at, speed)
	if RanksStrike.press(e, p):
		return chase
	if at.length() > trigger * CommanderSpacing.data().rank_in:
		at = RanksStrike.spot_for(e, p, boss_of(CommanderFormation.members))
		if at == Vector2.INF:  # 영웅이 큰 대장 품 안이라 겹치지 않고는 안 닿는다: 제자리에서 기다린다 (오래면 RanksStrike.press)
			return walk(e, p, place_of(e, p), speed)
	var v := _way(e, p, at, speed * OffscreenCatchup.mult(e))
	return v if v.length() > speed * 0.3 or e.global_position.distance_to(p.global_position) <= trigger else chase


## 적장이 아닌 큰 몸 (무사·중장·방패)의 대장전 걸음 (TellTurn.step): 쉬거나 기다리는 동안 제자리, 칠 때가 되면 제 각으로.
static func step(e: Enemy, p: Player, chase: Vector2, speed: float) -> Vector2:
	if not on(CommanderFormation.members) or not takes(e) or not CommanderFormation.has_slot(e, p) or place_of(e, p) == Vector2.INF:
		return chase
	if e.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(e) != Vector2.INF or (e.brain and e.brain.sweep_left > 0.0):
		return chase
	var a := e.attack
	if RanksStrike.stays(e, p):
		e.set_meta(RanksStrike.GOING, [FightSense.now() + 0.3, e.global_position - p.global_position, -INF])  # 선 데서 1.12배까지 밀려나지 않게
		return Vector2.ZERO
	var ready := a.state == EnemyAttack.State.READY and RanksStrike.leaves(e, p, speed) and not TellTurn.waiting(e) and not (e.brain and e.brain.on_ring)
	return go_in(e, p, chase, speed) if ready else CommanderFormation.walk(e, p, speed)


## 대장의 걸음 (CommanderMoves.tick): 걷다가 제 그림이 큰 몸과 겹치면 옆으로 비껴 걷는다 — 치는 중이거나 맞아 멎은 몸은 스스로 못 비킨다. 내닫기·공격은 그대로.
static func skirt(boss: Enemy, v: Vector2, speed: float) -> Vector2:
	if not boss.data.is_boss or not on(CommanderFormation.members) or speed <= 1.0 or v.length() > speed * 1.6 or v.length() < 1.0:  # 서 있는 대장은 선 자세로 미끄러지지 않는다
		return v
	var out := Vector2.ZERO
	for o in CommanderFormation.bodies:
		if is_instance_valid(o) and o != boss:
			out += DrawnApart.push(boss.global_position - o.global_position, DrawnApart.body_of(boss), DrawnApart.body_of(o), boss._seed_id() < o._seed_id())
	if out == Vector2.ZERO:
		return v
	var to := (v + out * speed).limit_length(maxf(speed, v.length()))
	var n := v.normalized()
	return to + n * maxf(v.length() * 0.3 - to.dot(n), 0.0)  # 앞을 막아도 서 버리지는 않는다


## 다른 큰 몸과 겹친 채로는 새 예고를 시작하지 않는다 (먼저 벌어진다, 길어야 rank_wait초). 적장은 CommanderTurn, 무사·중장·방패는 TellTurn이 묻는다.
static func crowd_wait(e: Enemy) -> bool:
	if not on(CommanderFormation.members) or RanksStrike.pressing(e) or not CommanderFormation.crowded(e, 0.95):
		e.remove_meta(CROWD)
		return false
	var now := FightSense.now()
	if not e.has_meta(CROWD):
		e.set_meta(CROWD, now)
	return now - float(e.get_meta(CROWD)) < CommanderSpacing.data().rank_wait


## 덮인 채 맞아 멎은 큰 몸의 짧은 밀림 (EnemyHalt → RanksShove).
static func shove(e: Enemy, delta: float) -> void:
	RanksShove.tick(e, delta)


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
