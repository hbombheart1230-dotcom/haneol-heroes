class_name CommanderFormation
extends RefCounted
## 적장 대형 (사용자 12-25 "너무 뭉쳐서 싸워. 간격 대형 최적화"): 적장이 둘 이상이면 싸우는 내내 제자리를 지킨다. 값은 CommanderSpacingData.
##   앞줄 = 칼로 치는 적장 (영웅 칼 거리 밖 둘레), 뒷줄 = 쏘는·돕는 적장 (제 거리 preferred_range). 대장이 있으면 대장 쪽이 앞 한가운데.
##   모두 영웅의 한쪽 반 안에만 선다 — 반대쪽은 늘 물러날 길. 세로 화면이라 앞 방향은 위아래로 눕힌다 (axis_x).
##   영웅이 움직이면 앞 방향이 turn_deg/초로 따라 돌고, 적장은 제 걸음으로 걸어간다 (순간 이동 없음). 제자리에서도 조금씩 움직인다 (sway).
##   몸 간격은 그려진 몸의 타원 (너비 × 키 몫)이고 모든 걸음의 맨 끝에 건다 (part): 붙기 차례·피하기 걸음이 덮어쓰지 못하게.
## 자리 셈은 판 시각마다 한 번 (적장만, 졸병마다 도는 셈 없음). 영웅은 묶지 않는다.

const SLOT_KEEP := 1.5  ## 자리 나누기를 다시 보는 사이 (초)

static var _at := -INF
static var _roster := -1
static var _tree: SceneTree
static var members: Array[Enemy] = []
## 그려진 몸 간격을 보는 모두: 적장 + 무사·중장·방패병 (12-28).
static var bodies: Array[Enemy] = []
## 적 번호 → 자리 [앞 방향에서 각(라디안), 거리].
static var _slots := {}
## 대장이 아닌 큰 몸 둘의 가운데가 이만큼 (px) 넘게 떨어졌으면 그림이 절대 안 닿는다 (DrawnApart.apart ≥ 1): 짝마다 셈하기 전에 거른다.
static var clear_px := INF
## members의 대장 (refresh가 한 번 찾는다, BossRanks.boss_of). led = 대장이 있었나 (지워진 몸은 null과 같다고 나와서 따로).
static var lead: Enemy = null
static var led := false
## 같은 것을 발 자리 타원 (gap_of)으로: 이만큼 떨어지면 part_push가 ZERO.
static var oval_px := INF
static var _front := Vector2.ZERO
static var _dealt := -INF
static var _dealt_ids: Array = []
static var _half := Vector2.INF


static func reset() -> void:
	_at = -INF
	_roster = -1
	_tree = null
	members = []
	bodies = []
	lead = null
	led = false
	_slots = {}
	_front = Vector2.ZERO
	_dealt = -INF
	_dealt_ids = []
	CommanderTurn.reset()
	BossRanks.reset()


## 적장마다 틱마다 (대장·예고 중도): 모두 예고 중일 때도 차례·돌진·늦추기 셈이 멎지 않게 (EnemySteer.busy·CommanderMoves.tick, 독립 검토 12-25).
static func tick(e: Enemy) -> void:
	if CommanderSpacing.spaces(e) and CommanderSpacing.data().form_on and e.is_inside_tree():
		refresh(e.get_tree(), MetaRef.valid(e.target) as Node2D)


## 이번 시각의 적장·앞 방향·자리 (한 번만 센다). 적장이 죽거나 나오면 다시.
static func refresh(tree: SceneTree, hero: Node2D) -> void:
	var now := FightSense.now()
	if now == _at and _roster == EnemySteer.roster and _tree == tree:  # 몸이 사라지면 (바로 지워도) 나무에서 빠지며 roster가 오른다 (Enemy._exit_tree): 몸마다 다시 볼 것 없다
		return
	var gap := now - _at
	var fresh := gap > 3.0 or gap < 0.0 or _tree != tree
	_at = now
	_roster = EnemySteer.roster
	_tree = tree
	bodies = []
	var bigs := CommanderSpacing.bigs(tree)
	_measure_far(bigs)  # 분신도 벌어지는 셈을 부르므로 거르기 전에
	bodies.assign(bigs.filter(func(e: Enemy) -> bool: return not EnemyClones.is_decoy(e)))  # 분신은 차례·자리를 안 갖는다
	members = []
	members.assign(bodies.filter(CommanderSpacing.spaces))
	lead = null
	for e in members:
		if e.data.is_boss:
			lead = e
			break
	led = lead != null
	CommanderTurn.watch(members, now, fresh, gap)
	var ranks := BossRanks.on(members)  # 대장전: 무사·중장·방패까지 자리를 받는다 (12-29)
	var placed := bodies if ranks else members
	if hero == null or placed.size() < 2:
		_slots = {}
		_front = Vector2.ZERO
		_dealt_ids = []
		return
	_half = view_half(hero)
	var d := CommanderSpacing.data()
	var want := front_of(members.map(func(e: Enemy) -> Vector2: return e.global_position - hero.global_position), _boss_off(hero), d.axis_x)
	if fresh or _front == Vector2.ZERO or absf(_front.angle_to(want)) > deg_to_rad(d.front_flip_deg):
		_front = want  # 영웅이 사이를 뚫고 지나갔다: 적장이 있는 쪽을 새 앞으로 (반대편으로 뛰어 돌지 않게)
		_dealt = -INF
	else:
		var lim := deg_to_rad(d.turn_deg) * gap
		_front = _front.rotated(clampf(_front.angle_to(want), -lim, lim))
	var ids := placed.map(func(e: Enemy) -> int: return e.get_instance_id())
	if ids != _dealt_ids or now - _dealt > SLOT_KEEP:
		_deal(hero, d)
		BossRanks.deal(bodies if ranks else members, hero as Player)
		if ranks:
			for e in bodies.filter(BossRanks.takes):
				_slots[e.get_instance_id()] = _slots.get(e.get_instance_id(), [0.0, 200.0])
		_dealt = now
		_dealt_ids = ids


static func _boss_off(hero: Node2D) -> Vector2:
	for e in members:
		if e.data.is_boss:
			return e.global_position - hero.global_position
	return Vector2.ZERO


## 순수: 앞 방향. 대장이 있으면 대장 쪽, 없으면 적장들 방향의 가운데. 가로는 axis_x만큼 줄여 위아래로 눕힌다.
static func front_of(offs: Array, boss: Vector2, axis_x: float) -> Vector2:
	var v := boss.normalized()
	if boss == Vector2.ZERO:
		for o: Vector2 in offs:
			v += o.normalized()
	v.x *= axis_x
	return v.normalized() if v.length_squared() > 0.0001 else Vector2.UP


## 자리 나누기: 지금 서 있는 각의 차례대로 (서로 엇갈려 지나가지 않게).
static func _deal(hero: Node2D, d: CommanderSpacingData) -> void:
	var near: Array[Enemy] = []
	var far: Array[Enemy] = []
	var boss := false
	for e in members:
		boss = boss or e.data.is_boss
		if takes_slot(e):
			(far if keeps_range(e) else near).append(e)
	_slots = {}
	for row: Array in [near, far]:
		row.sort_custom(func(a: Enemy, b: Enemy) -> bool:
			var x := _front.angle_to(a.global_position - hero.global_position)
			var y := _front.angle_to(b.global_position - hero.global_position)
			return x < y or (x == y and a._seed_id() < b._seed_id()))
	var p := hero as Player
	var ring := CommanderEngage.ring_of(p, CommanderMoves.data()) if p else 200.0
	var lean := 0.0  # 앞줄이 없거나 하나면 뒷줄 하나는 제가 있던 쪽으로 비켜 선다
	if not far.is_empty():
		lean = 1.0 if _front.angle_to(far[0].global_position - hero.global_position) >= 0.0 else -1.0
	var side := 1.0
	if not near.is_empty():
		side = 1.0 if _front.angle_to(near[0].global_position - hero.global_position) >= 0.0 else -1.0
	var a := row_angles(near.size(), boss, d.front_deg, side)
	var b := row_angles(far.size(), boss or near.size() % 2 == 1, d.back_deg, lean)
	for i in near.size():
		_slots[near[i].get_instance_id()] = [deg_to_rad(a[i]), RiderStance.ring(near[i], ring)]
	for i in far.size():
		_slots[far[i].get_instance_id()] = [deg_to_rad(b[i]), back_dist(far[i], ring)]


## 뒷줄 거리: 제 거리를 지키되 앞줄보다 가깝지 않게, 다만 쥔 공격이 닿는 데까지만 (사임당 칼 거리 230: 북잡이 사거리 210 밖에 서서 안 치던 것).
static func back_dist(e: Enemy, ring: float) -> float:
	var reach := e.attack.data.trigger_range - CommanderSpacing.data().sway_px - 10.0
	return maxf(e.data.preferred_range, minf(ring, reach))


## 순수: 한 줄 n마리의 각 (도, 왼쪽부터). keep_mid = 한가운데는 비운다 (대장이나 앞줄 적장 뒤로 가려지지 않게), 홀수면 lean 쪽에 하나 더. 모두 ±85도 안.
static func row_angles(n: int, keep_mid: bool, step: float, lean: float) -> Array[float]:
	var out: Array[float] = []
	if not keep_mid:
		var gap := minf(step, 170.0 / maxi(n - 1, 1))
		for i in n:
			out.append((i - (n - 1) * 0.5) * gap)
		return out
	@warning_ignore("integer_division")
	var left := (n + (1 if lean < 0.0 else 0)) / 2
	for i in range(left, 0, -1):
		out.append(-i * minf(step, 85.0 / left))
	for i in range(1, n - left + 1):
		out.append(i * minf(step, 85.0 / (n - left)))
	return out


## 제자리를 받는 적장: 걸을 수 있고, 대형 구성원·기마 달리기가 아니다.
static func takes_slot(e: Enemy) -> bool:
	return CommanderSpacing.yields(e) and e.attack != null and e.formation == null and e.move_speed > 1.0 and GallopRun.data_of(e) == null


## 돌진 차례를 기다리는 기마가 달릴 쪽 (영웅 둘레 rush_orbit px, 화면 안). 기다릴 것이 없으면 ZERO.
static func rush_orbit(e: Enemy) -> Vector2:
	var d := CommanderSpacing.data()
	var p := MetaRef.valid(e.target) as Player
	if not d.form_on or p == null or not CommanderSpacing.yields(e) or e.attack == null or not CommanderTurn.is_rush(e):
		return Vector2.ZERO
	refresh(e.get_tree(), p)
	if not CommanderTurn.rush_busy(e, FightSense.now()):
		return Vector2.ZERO
	var off := e.global_position - p.global_position
	var side := 1.0 if off.orthogonal().dot(GallopRun.of(e).heading) <= 0.0 else -1.0
	var to := fit(off.normalized().rotated(0.5 * side) * d.rush_orbit, _half, d.view_pad)
	return (to - off).normalized()


static func keeps_range(e: Enemy) -> bool:
	return e.data.preferred_range > 0.0 or e.attack.is_shoot()


## 켜져 있고 이 적장의 자리가 있나.
static func has_slot(e: Enemy, p: Player) -> bool:
	if not CommanderSpacing.data().form_on or not CommanderSpacing.gives_way(e) or not e.is_inside_tree():
		return false
	refresh(e.get_tree(), p)
	return _slots.has(e.get_instance_id())


## 제자리로 가는 걸음 (has_slot 뒤). speed = 제 걷는 빠르기.
static func walk(e: Enemy, p: Player, speed: float) -> Vector2:
	var d := CommanderSpacing.data()
	var rank := BossRanks.place_of(e, p) if BossRanks.on(members) else Vector2.INF
	if rank != Vector2.INF:
		return BossRanks.walk(e, p, rank, speed)
	var s: Array = _slots[e.get_instance_id()]
	var ph := FightSense.now() * d.sway_speed + float(e._seed_id() % 7)
	var sway := 0.0 if e.data.stance else 1.0  # 기마는 선 자리에서 흔들리지 않는다 (37)
	var dir := _front.rotated(float(s[0]) + deg_to_rad(d.sway_deg) * sin(ph) * sway)
	var at := fit(dir * (float(s[1]) + d.sway_px * cos(ph * 0.7) * sway), _half, d.view_pad)
	for o in members:  # 대장이 움직여 자리를 덮으면 그 곁으로 비킨 자리
		if o != e and is_instance_valid(o) and o.data.is_boss:
			at = BossRanks.beside(e, o, at, p, 0.0) if d.rank_on else beside(at, ahead(o) - p.global_position, gap_of(e, o), _half, d.view_pad)
	return walk_dir(e.global_position - p.global_position, at, speed, d)


## 순수: 영웅 둘레를 따라 자리 at으로 (둘 다 영웅에서). 각이 많이 남으면 둘레를 돌고 (영웅을 뚫지 않게), 가까우면 곧장·가까울수록 천천히.
static func walk_dir(me: Vector2, at: Vector2, speed: float, d: CommanderSpacingData) -> Vector2:
	var left := at - me
	var dist := left.length()
	if dist < 1.0:
		return Vector2.ZERO
	var v := left / dist
	var turn := me.angle_to(at)
	if absf(turn) > 0.6 and me.length() > 1.0:
		var out := me.normalized()
		v = (out.orthogonal() * -signf(turn) + out * clampf((at.length() - me.length()) / 80.0, -1.0, 1.0)).normalized()
	return v * speed * (d.run_mult if dist > d.run_from else clampf(dist / d.slow_px, 0.0, 1.0))


## 순수: 대장 (boss, 영웅에서)의 타원 gap을 벗어난 가장 가까운 자리. 제 쪽으로 deg도까지 돌아 보고, 그래도 덮이면 조금씩 멀리.
static func beside(at: Vector2, boss: Vector2, gap: Vector2, half: Vector2, pad: float, square: bool = false, deg: float = 100.0) -> Vector2:
	if gap.x <= 0.0 or gap.y <= 0.0 or _far((at - boss) / gap, square) >= 1.0:
		return at
	var turn := boss.angle_to(at)
	var side := 1.0 if turn >= 0.0 else -1.0
	for far in 3:
		var r := at.length() + far * 60.0
		var a := absf(turn)
		while a <= deg_to_rad(deg):
			var q := fit(boss.normalized().rotated(a * side) * r, half, pad)
			if _far((q - boss) / gap, square) >= 1.0:
				return q
			a += deg_to_rad(10.0)
	return at


static func _far(q: Vector2, square: bool) -> float:
	return maxf(absf(q.x), absf(q.y)) if square else q.length()


## 순수: 화면 밖 자리는 안으로 — 옆으로 넘치면 거리를 앞뒤 (세로)로 옮긴다.
static func fit(at: Vector2, half: Vector2, pad: float) -> Vector2:
	if half == Vector2.INF:
		return at
	var lim := half - Vector2(pad, pad)
	if absf(at.x) <= lim.x:
		return Vector2(at.x, clampf(at.y, -lim.y, lim.y))
	var r := at.length()
	var y := sqrt(maxf(r * r - lim.x * lim.x, 0.0)) * (1.0 if at.y >= 0.0 else -1.0)
	return Vector2(lim.x * signf(at.x), clampf(y, -lim.y, lim.y))


static func view_half(n: Node2D) -> Vector2:
	var cam := n.get_viewport().get_camera_2d() if n.is_inside_tree() else null
	return n.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2.INF


## 모든 걸음의 끝: 다른 적장과 그려진 몸이 겹치면 벌어지는 쪽으로 (겹친 쪽으로 다가가는 몫은 뺀다).
static func part(e: Enemy, v: Vector2, p: Player, speed: float) -> Vector2:
	if not CommanderSpacing.data().form_on or not CommanderSpacing.gives_way(e) or e.formation != null or not e.is_inside_tree() or speed <= 1.0 or v.length() > speed * 1.6:  # 내닫기·비켜서기·기마 달리기는 그대로
		return v
	refresh(e.get_tree(), p)
	var push := parting(e)
	if push == Vector2.ZERO:
		return v
	var n := push.normalized()
	v -= n * minf(v.dot(n), 0.0)
	var d := CommanderSpacing.data()
	var run := d.rank_run if BossRanks.on(members) else d.part_run_boss if BossRanks.boss_of(members) != null else d.part_run
	return (v + push * speed).limit_length(maxf(speed * run, v.length()))


## 공격이 끝난 뒤 (회복의 settle_from 뒤, 이어치기 아님): 겹친 채 서 있지 않게 걸어서 벌어진다. 걷는 그림으로 (친 자세 그대로 밀리면 미끄러져 보인다, 12-25 영상).
static func settle(e: Enemy) -> Vector2:
	var d := CommanderSpacing.data()
	var a := e.attack
	if not d.form_on or a == null or a.state != EnemyAttack.State.RECOVER or a.recover_ratio() < d.settle_from or a.is_chaining() \
			or e.is_charging() or e.formation != null or not CommanderSpacing.gives_way(e) or not e.is_inside_tree() or GallopRun.data_of(e) != null:
		return Vector2.ZERO
	refresh(e.get_tree(), MetaRef.valid(e.target) as Node2D)
	var push := parting(e)
	if push.length() < 0.3:
		return Vector2.ZERO
	var old: Array = e.get_meta(&"pose", [])
	if old.is_empty() or old[0] == "run":
		e.set_meta(&"pose", ["run", EnemyAttack.now_sec() + 0.1])  # EnemySprite.pose_anim: 공격 자세 대신 걸음
	return push.normalized() * d.settle_speed * e.speed_scale()


## 다른 적장에게서 벌어지는 쪽 (겹칠수록 셈, 겹치지 않으면 ZERO).
static func parting(e: Enemy) -> Vector2:
	var out := Vector2.ZERO
	if BossRanks.on(members):
		return BossRanks.parting(e) * CommanderSpacing.data().part_push
	var cut := INF if e.data.is_boss else oval_px * oval_px
	var me := e.global_position
	for o in bodies:
		if o == e or not is_instance_valid(o) or not o.is_inside_tree() or (not o.data.is_boss and me.distance_squared_to(o.global_position) > cut):
			continue
		out += part_push(e.global_position - ahead(o), gap_of(e, o), e._seed_id() < o._seed_id())
	return out * CommanderSpacing.data().part_push


## 비켜야 할 자리: 대장은 boss_ahead초 뒤에 올 곳 (걸어오는 대장을 미리 비킴), 그 밖엔 지금 자리.
static func ahead(o: Enemy) -> Vector2:
	if not o.data.is_boss or (CommanderSpacing.data().rank_on and (o.is_stunned() or o.is_frozen())):  # 멎은 대장의 velocity는 멎기 전 값이 남아 있다 (12-29: 무너진 대장을 100px 어긋난 데서 비키던 것)
		return o.global_position
	var land := BossRanks.landing(o) if CommanderSpacing.data().rank_on else Vector2.INF
	if land != Vector2.INF:
		return land
	return o.global_position + o.velocity * CommanderSpacing.data().boss_ahead


static func _measure_far(bigs: Array[Enemy]) -> void:
	var most := Vector2.ZERO
	var low := 0.0
	for e in bigs:
		if not e.data.is_boss:
			var b := DrawnApart.body_of(e)
			most = most.max(Vector2(b.x, b.y))
			low = maxf(low, absf(b.z - b.y * 0.5))
	var d := CommanderSpacing.data()
	clear_px = Vector2(most.x, most.y + low * 2.0).length() * 1.02  # 32비트 셈의 끝자리 여유
	oval_px = maxf(most.x * d.gap_x, most.y * d.gap_y) * 1.02


## 다른 큰 몸 그림까지 가장 가까운 정도 (DrawnApart.apart, 1 이상 = 안 덮임).
## limit보다 먼 것은 얼마나 먼지 안 잰다 (INF).
static func nearest(e: Enemy, limit: float) -> float:
	var least := INF
	var cut := INF if e.data.is_boss else pow(clear_px * limit, 2.0)
	var mine := DrawnApart.body_of(e)
	var me := e.global_position
	for o in bodies:
		if is_instance_valid(o) and o != e and o.is_inside_tree() and (o.data.is_boss or me.distance_squared_to(o.global_position) <= cut):
			least = minf(least, DrawnApart.apart(me - o.global_position, mine, DrawnApart.body_of(o)))
	return least


## 지금 다른 적장과 많이 겹쳐 있나 (타원 k배 안).
static func crowded(e: Enemy, k: float) -> bool:
	if BossRanks.on(members):
		return nearest(e, k) < k
	for o in bodies:
		if o != e and is_instance_valid(o) and o.is_inside_tree() and ((e.global_position - o.global_position) / gap_of(e, o)).length() < k:
			return true
	return false


## 두 적장이 두어야 할 사이 (가로, 세로): 너비 합의 절반 × gap_x, 키 합의 절반 × gap_y.
static func gap_of(a: Enemy, b: Enemy) -> Vector2:
	var d := CommanderSpacing.data()
	var x := CommanderSpacing.drawn(a)
	var y := CommanderSpacing.drawn(b)
	return Vector2((x.x + y.x) * 0.5 * d.gap_x, (x.y + y.y) * 0.5 * (d.gap_y_boss if a.data.is_boss or b.data.is_boss else d.gap_y))


## 순수: 타원 gap 안이면 벌어지는 쪽 (0~1, 타원이라 좁은 가로로 먼저 빠진다). 같은 자리면 tie로 좌우를 가른다.
static func part_push(off: Vector2, gap: Vector2, tie: bool) -> Vector2:
	if gap.x <= 0.0 or gap.y <= 0.0:
		return Vector2.ZERO
	var q := off / gap
	var k := q.length()
	if k >= 1.0:
		return Vector2.ZERO
	var dir := q / gap
	if absf(q.x) < 0.05:
		dir.x = (0.5 if tie else -0.5) / gap.x  # 똑바로 앞뒤: 옆으로 갈라 선다
	return dir.normalized() * (1.0 - k)
