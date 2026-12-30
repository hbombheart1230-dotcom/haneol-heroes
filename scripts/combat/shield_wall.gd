class_name ShieldWall
extends RefCounted
## 방패 벽 (12-29 사용자 "방패도 대형쌓고 앞에선 안뚤리고 질기고"): 무리(ShieldBand)의 방패가 둘 이상이면 어깨를 맞대 한 줄로 서서 천천히 밀고 온다.
## 줄 가운데(at)와 앞쪽(front)만 앞 방패의 틱에서 움직이고, 방패마다 제 칸으로 걷는다. 앞쪽은 느리게 돌아서 옆으로 돌아가면 끝 방패부터 열린다.
## 하나가 빠지면 그 칸이 close_time초 비었다가 남은 방패가 어깨를 다시 맞댄다. 난수 없음.

static var DATA: ShieldMarchData = load("res://data/combat/shield_march.tres")  # preload는 불러오는 차례에 따라 순환 참조


## 방패들을 지금 선 차례대로 칸에 넣는다 (서로 엇갈려 지나가지 않게).
static func cell(b: ShieldBand) -> void:
	var side := b.front.orthogonal()
	b.shields.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return (x.global_position - b.at).dot(side) < (y.global_position - b.at).dot(side))
	b.width = b.shields.size()
	b.gap = 0.0
	for x in b.shields:
		b.gap = maxf(b.gap, CommanderSpacing.drawn(x).x * DATA.wall_apart)
	b.wall = b.wall or b.width > 1
	b.close_at = INF
	b.hole = -1.0
	b.cells.clear()
	for i in b.width:
		b.cells[b.shields[i].get_instance_id()] = i
	_stack(b)


## 그리는 차례 (적은 나온 차례대로 겹쳐 그려진다): 뒤 사람 → 방패들, 방패 든 쪽 사람이 옆 사람을 덮게. 서로의 차례만 맞바꾼다.
static func _stack(b: ShieldBand) -> void:
	var row: Array[Enemy] = b.shields.duplicate()
	row.reverse()
	var order: Array[Enemy] = b.men + row if b.front.y >= 0.0 else row + b.men
	var home := b.shields[0].get_parent()
	order.assign(order.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.get_parent() == home))
	var at: Array = order.map(func(e: Enemy) -> int: return e.get_index())
	at.sort()
	for k in order.size():
		home.move_child(order[k], at[k])


## 벽이 처음 선다: 방패가 더 많이 있는 쪽 (영웅의 위나 아래, 같으면 가까운 쪽)에 가로로 자리를 잡고, 건너편에 있던 방패는 그리로 돌아와 선다.
static func start(b: ShieldBand, hero: Vector2) -> void:
	var up: Array[Enemy] = []
	var down: Array[Enemy] = []
	for s in b.shields:
		(up if s.global_position.y <= hero.y else down).append(s)
	var crew := up if up.size() > down.size() or (up.size() == down.size() and _near(up, hero) <= _near(down, hero)) else down
	var side := 1.0 if crew == up else -1.0  # 줄이 볼 쪽 (아래 = 1)
	var off := middle(crew) - hero
	off.y = -side * maxf(absf(off.y), DATA.plant_dist)
	off.x = clampf(off.x, -absf(off.y) * DATA.wall_beside, absf(off.y) * DATA.wall_beside)
	var sp := b.shields[0].get_parent() as EnemySpawner
	b.at = sp.bounded(hero + off) if sp else hero + off
	b.front = Vector2(0.0, side)
	b.front = toward(b, hero)
	cell(b)


static func _near(list: Array[Enemy], hero: Vector2) -> float:
	return INF if list.is_empty() else middle(list).distance_to(hero)


## 줄이 볼 쪽: 영웅 쪽이되 가로 차이는 줄이고 (wall_flat) wall_tilt도 넘게는 기울지 않는다. 줄은 늘 화면에 가로로 눕고, 옆으로 돌아 들어가는 것이 답이다.
static func toward(b: ShieldBand, hero: Vector2) -> Vector2:
	var side := 1.0 if b.front.y >= 0.0 else -1.0
	var d := hero - b.at
	var lim := deg_to_rad(DATA.wall_tilt)
	return Vector2(0.0, side).rotated(-side * clampf(atan2(d.x * DATA.wall_flat, maxf(d.y * side, 1.0)), -lim, lim))


## 벽 가운데가 갈 자리: 영웅의 바로 위나 아래 (제가 온 쪽). 영웅이 줄 뒤로 갔으면 그 자리 (돌아설 때까지 안 간다).
static func goal(b: ShieldBand, hero: Vector2) -> Vector2:
	var side := 1.0 if b.front.y >= 0.0 else -1.0
	var far := (hero.y - b.at.y) * side
	if far <= 0.0:
		return b.at
	var back := 0.0
	for o: ShieldBand in ShieldBand.of.values():  # 같은 쪽에 더 가까운 벽이 있으면 그 뒤에 선다 (한 자리에 포개지지 않게)
		if o != b and o.wall and o.front.y * side > 0.0:
			var gap := far - (hero.y - o.at.y) * side
			if gap > 0.0 or (gap == 0.0 and o.get_instance_id() < b.get_instance_id()):
				back = DATA.wall_behind
	if b.host:  # 활병을 맡았으면 영웅을 밀지 않고 그 앞을 지킨다 (다가오면 조금씩 물러나고, 코앞이면 버틴다)
		return hero - Vector2(0.0, side * (ShieldScreen.stop(b.host.data) + back))
	return hero - Vector2(0.0, side * (clampf(far, minf(DATA.wall_keep, DATA.push_dist), DATA.push_dist) + back))


## 영웅이 줄 뒤에 about_time초 있으면 그 자리에서 뒤로 돈다 (칸은 지금 선 차례로 다시, 앞면은 저마다 제 빠르기로 돈다).
static func _about(b: ShieldBand, hero: Vector2, now: float) -> void:
	var side := 1.0 if b.front.y >= 0.0 else -1.0
	if (hero.y - b.at.y) * side >= 0.0:
		b.behind = -1.0
	elif b.host and (b.at.y - hero.y) * side <= ShieldScreen.depth():
		b.behind = -1.0  # 활병 사이에 있다: 넘어가도 또 등 뒤라 왔다 갔다만 한다. 등을 내준 채 무너진다
	elif b.behind < 0.0:
		b.behind = now
	elif now - b.behind >= DATA.about_time:
		b.behind = -1.0
		if b.host:  # 활병을 가운데 두고 반대쪽으로 돌아가 다시 막는다
			b.trip = true
			ShieldMarch._to(b, ShieldMarch.Phase.GATHER, now)
			b.at -= Vector2(0.0, side) * ShieldScreen.depth()
		b.front = Vector2(0.0, -side)
		b.front = toward(b, hero)
		ShieldScreen.line_up(b)
		cell(b)


static func middle(list: Array[Enemy]) -> Vector2:
	var mid := Vector2.ZERO
	for s in list:
		mid += s.global_position
	return mid / maxi(list.size(), 1)


## 늦게 나온 방패병: 곁에 자리가 남은 무리가 있으면 줄 끝에 선다.
static func join(e: Enemy, hero: Vector2) -> bool:
	for b: ShieldBand in ShieldBand.of.values():
		if b.shields.is_empty() or b.shields.size() >= DATA.wall_max or b.shields[0].get_parent() != e.get_parent() \
				or b.shields[0].global_position.distance_to(e.global_position) > DATA.pair_radius or ShieldCall._paired(e, b.shields[0]):
			continue
		b.shields.append(e)
		b.most = maxi(b.most, b.shields.size())
		b.add(e)
		if b.wall:
			cell(b)
		else:
			start(b, hero)
			ShieldMarch._to(b, ShieldMarch.Phase.GATHER, EnemyAttack.now_sec())  # 둘이 모일 때까지
		return true
	return false


## 벽의 한 틱 (앞 방패만): 앞쪽을 천천히 돌리고, 나아가는 동안 줄 가운데를 영웅 쪽으로 옮기고, 빈칸을 메운다. way = 나아갈 쪽.
static func tick(b: ShieldBand, hero: Vector2, way: Vector2, dt: float, moving: bool, now: float) -> void:
	var lim := deg_to_rad(DATA.wall_turn_deg) * dt
	_about(b, hero, now)
	b.front = b.front.rotated(clampf(b.front.angle_to(toward(b, hero)), -lim, lim)).normalized()
	if now >= b.close_at:
		cell(b)
	var lead := b.shields[0]
	var off := 0.0
	var pull := Vector2.ZERO
	var near := 0
	for s in b.shields:
		var to := s.global_position - point(b, s)
		if to.length() <= b.gap * 2.0:  # 더 먼 것은 아직 둘러 오는 방패: 줄을 끌고 가지 않는다
			off = maxf(off, to.length())
			pull += to
			near += 1
	b.trip = b.trip and near * 2 < b.shields.size() and now - b.since < DATA.trip_max
	if b.trip:
		pass  # 새 자리로 걸어오는 중: 줄은 기다린다
	elif near == 0 or (off > b.gap * DATA.stuck and b.phase != ShieldMarch.Phase.GATHER):  # 돌·화로에 걸렸다: 줄을 몸 있는 데로
		b.at = b.at + pull / near * minf(dt * 2.0, 1.0) if near > 0 else b.at.lerp(middle(b.shields), minf(dt * 2.0, 1.0))
	elif moving:
		_look_aside(b, now)
		if b.aside != 0.0:
			way = (way * 0.4 + b.front.orthogonal() * signf(b.aside)).normalized()
		b.at += way * lead.move_speed * lead.speed_scale() * (DATA.wall_pace if off < b.gap * 0.5 and not b.lags else DATA.wall_pace * DATA.gather_pace) * dt
	var sp := lead.get_parent() as EnemySpawner
	if sp:
		b.at = sp.bounded(b.at)
	if DATA.wall_keep > 0.0:
		_keep_out(b, MetaRef.valid(sp.target if sp else lead.target) as Player, dt)  # 풀숲에 숨은 영웅도 방패를 지나가지는 못한다


## 벽에 서서 버티는 방패인가 (무너지지 않은 앞줄).
static func stands(e: Enemy, now: float) -> bool:
	var b := ShieldBand.band_of(e)
	return b != null and b.wall and b.shields.has(e) and not ShieldGrunt.is_down(e, now)


## 방패 사이로 치는 것은 한 번에 하나: 하나가 치는 동안 나머지는 방패를 세우고 기다린다.
static func one_strikes(b: ShieldBand) -> void:
	var hit := false
	for s in b.shields:
		hit = hit or s.attack.is_busy()
	for s in b.shields:
		if hit and not s.attack.is_busy():
			s.attack.hold(0.15)


## 방패 하나가 무너진다: 튀는 획과 먼지, 뒤로 밀려나 줄에 틈이 바로 보인다.
static func fall(e: Enemy, now: float) -> void:
	ShieldGrunt.drop(e, now, e.data.behaviour.heavy_break_time)
	if e.reaction:  # 뒤로 젖혀져 눕는다 (있는 넘어짐: 치던 것도 끊긴다)
		e.reaction.jolt(-(e.get_meta(ShieldBlock.FACE, Vector2.DOWN) as Vector2))
		EnemyHits.knock_down(e, true)
	e.knockback -= (e.get_meta(ShieldBlock.FACE, Vector2.DOWN) as Vector2) * DATA.fall_push
	ShieldMarch.thud(e)
	ShieldPose.sparks(e, DATA.fall_look)


## 선 방패 앞면에서 멈춘다: 파고든 만큼 도로 민다 (제 걸음 빠르기까지, 내닫는 중·뒤로 돈 뒤는 그대로).
static func _keep_out(b: ShieldBand, p: Player, dt: float) -> void:
	if p == null or p.is_dashing():
		return
	for s in b.shields:
		var at := point(b, s)
		if s.global_position.distance_to(at) > b.gap:
			continue  # 아직 자리에 오지 않은 방패는 막지 않는다
		var off := p.global_position - at  # 조금 밀렸거나 치는 중이어도 줄의 앞면은 그대로
		var deep := DATA.wall_keep - off.dot(b.front)
		if deep > 0.0 and deep < DATA.wall_keep and absf(off.dot(b.front.orthogonal())) < b.gap * 0.5:
			p.move_and_collide(b.front * minf(deep, p.move_speed * DATA.keep_speed * dt))
			if p.walk_area.size() >= 3:
				p.global_position = WalkArea.clamp_point(p.walk_area, p.global_position)
			return


## 줄이 갈 앞에 돌·통이 있나 (look_gap초에 한 번). 있으면 네 칸이 모두 비는 가장 가까운 옆자리를 찾아 줄째 옮긴다.
static func _look_aside(b: ShieldBand, now: float) -> void:
	if now < b.aside_at:
		return
	b.aside_at = now + DATA.look_gap
	b.aside = 0.0
	var sp := b.shields[0].get_parent() as EnemySpawner
	if sp == null or not sp.blocked_check.is_valid() or _clear(b, sp, 0.0):
		return
	var k := DATA.aside_step
	while k <= DATA.aside_max:
		for s: float in [k, -k]:
			if _clear(b, sp, s):
				b.aside = s
				return
		k += DATA.aside_step


static func _clear(b: ShieldBand, sp: EnemySpawner, off: float) -> bool:
	var side := b.front.orthogonal()
	for s in b.shields:
		var p := point(b, s) + side * off
		if off != 0.0 and sp.bounded(p) != p:
			return false
		for f: float in [0.0, 0.5, 1.0]:
			if bool(sp.blocked_check.call(p + b.front * DATA.ahead * f, sp.spawn_clearance)):
				return false
	return true


## 이 방패의 자리.
static func point(b: ShieldBand, e: Enemy) -> Vector2:
	var i := int(b.cells.get(e.get_instance_id(), 0))
	var part := signf(i - b.hole) * DATA.hole_part if b.hole >= 0.0 else 0.0  # 틈이 난 동안 양옆이 벌어져 선다
	return b.at + b.front.orthogonal() * ((i - (b.width - 1) * 0.5) * b.gap + part)


## 다 모였나.
static func ready(b: ShieldBand) -> bool:
	for s in b.shields:
		if s.global_position.distance_to(point(b, s)) > b.gap * 0.25:
			return false
	return true


static func step(b: ShieldBand, e: Enemy, pace: float, now: float) -> Vector2:
	var to := point(b, e) - e.global_position
	if ShieldMarch.holding(e, now):
		if to.length() < b.gap * 0.3:
			return to * 4.0  # 맞아 밀린 만큼 세운 채 도로 붙는다
		ShieldMarch.lower(e)  # 옆이 비었다: 방패를 들고 메우러 간다
	var hero := MetaRef.valid(e.target) as Node2D
	if hero and to.length() > b.gap * 2.0 and absf((e.global_position - hero.global_position).angle_to(point(b, e) - hero.global_position)) > 0.9:
		return CommanderFormation.walk_dir(e.global_position - hero.global_position, point(b, e) - hero.global_position, pace, CommanderSpacing.data()).limit_length(pace)  # 건너편에서: 영웅을 뚫지 않고 둘러 온다
	return to.limit_length(1.0) * minf(pace, to.length() / 0.12)


## 뒤 자리 [줄에서 뒤로, 옆으로]: 방패 하나하나의 바로 뒤부터 채운다.
static func spot(b: ShieldBand, i: int) -> Vector2:
	var n := maxi(b.width, 2)
	if b.host:
		return ShieldScreen.spot(b.at, b.front, b.gap, n, ShieldScreen.planned(b.host.data, n), i)
	@warning_ignore("integer_division")
	var row := i / n
	return b.at - b.front * (DATA.wall_back + DATA.wall_row * row) + b.front.orthogonal() * (i % n - (n - 1) * 0.5) * b.gap


## 막는 앞면이 볼 쪽 (ShieldGrunt.tick): 벽에 선 동안은 줄의 앞, 아니면 to (영웅 쪽).
static func facing(e: Enemy, to: Vector2) -> Vector2:
	var b := ShieldBand.band_of(e)
	return b.front if b and b.wall and b.shields.has(e) else to


## 벽이 서 있는 동안 쏘는 차례는 한 줄만 (FormationBrain.volley_blocked): 벽 뒤의 줄, 뒤에 줄이 없으면 가장 먼저 나온 줄.
static func mutes(f: FormationBrain) -> bool:
	if ShieldBand.of.is_empty() or f.spawner == null or f.spawner.difficulty_mode > DATA.one_line_mode:
		return false
	for b: ShieldBand in ShieldBand.of.values():
		if not b.wall or b.shields.is_empty() or b.shields[0].get_parent() != f.spawner:
			continue
		var l := b.line()
		if l == null:
			for o: FormationBrain in f.spawner.formations:
				if not o.is_over():
					l = o
					break
		return l != null and l != f
	return false
