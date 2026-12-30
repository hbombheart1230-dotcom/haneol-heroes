class_name ShieldMarch
extends RefCounted
## 방패 무리 (37, 사용자 12-29 "방패병들도 전술이 안보여"): 방패병(ShieldGrunt.blocks_dash)이 가까운 졸병이나 활·총을 뒤에 숨기고 다가와,
## 영웅 앞에서 방패를 쿵 세운다. 둘 이상이면 어깨를 맞댄 벽 (ShieldWall)으로. 활·총은 숨어서도 제 줄의 박자에 쏜다.
## 앞은 평타로 안 뚫린다 (ShieldGrunt.on_hit): 기술 한 번이나 옆·뒤로 돌면 그 방패가 내려가고, 다 무너지면 뒤가 움찔하며 흩어진다.
##   모임 → 전진 → 세움 → (멀면 한 번 더) → 풀림: 졸병은 제 차례(GruntSquads)로 돌아가 싸운다. 벽은 무너질 때까지 밀고 온다.
## 뒤에 있는 동안 졸병은 치지 않는다. 무리 고르기는 방패병마다 look_gap초에 한 번, 나머지는 제 무리만 본다. 난수 없음. 어려움부터 길막기와 내닫기 막기.

enum Phase { GATHER, MARCH, PLANT }
static var DATA: ShieldMarchData = load("res://data/combat/shield_march.tres")  # preload는 불러오는 차례에 따라 순환 참조
const REST := &"shield_march_rest"
const LOOK := &"shield_march_look"
const GUARD := "guard"


static func clear() -> void:
	ShieldBand.of.clear()


static func band_of(e: Enemy) -> ShieldBand:
	return ShieldBand.band_of(e)


static func bound(e: Enemy) -> bool:
	return ShieldBand.bound(e)


static func fell(e: Enemy) -> void:
	ShieldBand.fell(e)


static func gone(e: Enemy) -> void:
	ShieldBand.gone(e)


## 방패병이 매 틱 (ShieldGrunt.tick). 무리가 있으면 돌리고, 없으면 가끔 찾는다.
static func tick(e: Enemy, now: float) -> void:
	if not DATA.on or not e.data.behaviour.blocks_dash or e.formation or not e.is_inside_tree():
		return
	if DATA.cap(e) == 0:
		return ShieldPose.tick(e, now, DATA)
	var b := band_of(e)
	if b:
		if b.shields[0] == e:
			_run(b, _seen(b, now), now)
		elif _missed(b, now) > DATA.mate_after:  # 앞 방패의 제 틱이 멎음 (기절·뜸·얼음): 남은 방패가 잇는다
			b.lose(b.shields[0], now)
			_run(b, _seen(b, now), now)
		return
	var boss := _boss()
	if boss:
		_guard_boss(e, boss, now)
	elif now >= float(e.get_meta(LOOK, -INF)):
		e.set_meta(LOOK, now + DATA.look_gap)
		_form(e, now)


## 이 무리가 돌았다. 반환 = 지난번부터 흐른 초 (벽이 나아가는 몫, 긴 끊김은 잘라서).
static func _seen(b: ShieldBand, now: float) -> float:
	var dt := clampf(now - b.clock, 0.0, 0.05)
	b.clock = now
	b.watch = now
	b.missed = 0.0
	return dt


static func _missed(b: ShieldBand, now: float) -> float:
	b.missed += minf(now - b.watch, 0.05)
	b.watch = now
	return b.missed


static func _boss() -> Enemy:
	return CommanderFormation.lead if CommanderFormation.led and is_instance_valid(CommanderFormation.lead) and not CommanderFormation.lead.health.is_dead() else null


## 혼자인 방패병이 무리를 지을 수 있나.
static func _free(e: Enemy, now: float) -> bool:
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead() or e.formation or bound(e) or now < float(e.get_meta(REST, -INF)) or ShieldGrunt.is_down(e, now) \
			or e.health.is_dead() or e.is_stunned() or e.attack == null or e.attack.is_busy():
		return false
	var d := e.global_position.distance_to(p.global_position)
	return d >= DATA.near and d <= DATA.far and not OffscreenCatchup.is_off(e.get_viewport(), e.global_position, 0.0)


static func _form(e: Enemy, now: float) -> void:
	if not _free(e, now):
		return
	var hero := e.target.global_position
	if ShieldWall.join(e, hero) or DATA.full(e, ShieldBand.of):
		return
	var b := ShieldBand.new()
	b.shields.append(e)
	var near: Array[Enemy] = []
	var mates: Array[Enemy] = []
	for n in EnemySteer.peers(e.get_tree()):
		if not is_instance_valid(n):
			continue
		var o := n as Enemy
		if o == null or o == e or o.data == null or o.health.is_dead():
			continue
		if o.data.is_boss:
			return
		var d := o.global_position.distance_to(e.global_position)
		if d <= DATA.call_radius and _follows(o):
			near.append(o)
		elif d <= DATA.pair_radius and ShieldGrunt.active(o) and o.data.behaviour.blocks_dash and _free(o, now):
			mates.append(o)
	var closer := func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(e.global_position) < y.global_position.distance_squared_to(e.global_position)
	mates.sort_custom(closer)
	b.shields.append_array(mates.slice(0, DATA.wall_max - 1))
	near.append_array(_archers(e))
	near.sort_custom(closer)
	b.men.assign(near.slice(0, DATA.men_max if b.shields.size() < 2 else DATA.wall_men))
	if b.men.size() < DATA.men_min and b.shields.size() < 2:
		return
	b.since = now
	b.clock = now
	b.watch = now
	for o: Enemy in b.shields + b.men:
		b.add(o)
	if b.shields.size() > 1:
		ShieldWall.start(b, hero)


## 뒤에 숨을 졸병: 차례를 기다리는 근접 졸병 (치는 중·들어가는 중·움찔·큰 몸은 아님).
static func _follows(o: Enemy) -> bool:
	return o.brain != null and o.brain.in_squad() and o.brain.sweep_left <= 0.0 and not CommanderSpacing.is_big(o) and not bound(o) and not GruntSquads.is_inside(o.brain.id) \
		and o.attack != null and not o.attack.is_busy() and not o.is_stunned() and not TroopFlinch.flinching(o)


## 곁의 쏘는 줄(둥근 대형 아님)에서 뒤에 숨을 활·총. 대형에는 그대로 남아 줄과 같은 순간에 쏘고, 풀리면 제자리로 돌아간다.
static func _archers(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var sp := e.get_parent() as EnemySpawner
	for f: FormationBrain in (sp.formations if sp else []):
		if not f.is_over() and f.data.shape != FormationData.Shape.RING:
			for m: Enemy in f.alive():
				if m.attack and m.attack.is_shoot() and not bound(m) and not m.is_stunned() and m.global_position.distance_to(e.global_position) <= DATA.line_radius:
					out.append(m)
	return out


## 한 틱: 빠진 사람 빼기 → 무너짐 → 단계.
static func _run(b: ShieldBand, dt: float, now: float) -> void:
	var e := b.shields[0]
	var p := MetaRef.valid(e.target) as Player
	for o in b.men.duplicate():
		if not is_instance_valid(o) or o.health.is_dead() or o.launch.active():
			b.leave(o)
	var last := MetaRef.valid(e.target) as Node2D
	if p == null and last and b.wall and not _boss():  # 영웅이 풀숲에 숨었다 (GrassHide 미끼): 벽은 풀리지 않고 마지막으로 본 쪽을 막고 선다
		if not _opened(b, last, now):
			ShieldWall.tick(b, last.global_position, Vector2.ZERO, dt, false, now)
		return
	if p == null or p.is_dead() or _boss() or (b.men.is_empty() and not b.wall):
		b.end(now, DATA.rest)
		return
	var d := (b.at if b.wall else e.global_position).distance_to(p.global_position)
	if not OffscreenCatchup.is_off(e.get_viewport(), b.at if b.wall else e.global_position, 0.0):
		b.off = -1.0
	elif b.off < 0.0:
		b.off = now
	if d > DATA.lost or (b.off >= 0.0 and now - b.off >= DATA.off_time):  # 영웅이 떠났다: 풀어 주어 저마다 따라붙는다 (OffscreenCatchup)
		b.end(now, DATA.rest)
		return
	if _opened(b, p, now):
		return
	b.lags = _trails(b)
	for o in b.men:
		if o.formation == null:
			o.attack.hold(0.1)  # 졸병은 뒤에 있는 동안 치지 않는다
	if b.wall:
		ShieldWall.one_strikes(b)
		ShieldWall.tick(b, p.global_position, _way(e, b.at, p), dt, b.phase == Phase.MARCH and d > DATA.push_dist, now)
	match b.phase:
		Phase.GATHER:
			if (now - b.since >= DATA.gather_time and (not b.wall or ShieldWall.ready(b) or now - b.since >= DATA.wall_gather)) or d <= DATA.plant_dist:
				_to(b, Phase.MARCH, now)
		Phase.MARCH:
			var line := b.line()
			if d <= (DATA.push_dist if b.wall and b.planted > 0 else DATA.plant_dist) or now - b.since >= DATA.march_max or (line and line.is_aiming() and d <= DATA.plant_far):
				_to(b, Phase.PLANT, now)
				b.planted += 1
				for s in b.shields:
					if not s.attack.is_busy():
						plant(s, now, DATA.plant_time)
				b.volley = line != null and line.is_aiming()
		Phase.PLANT:
			var shot := b.line()
			if shot and shot.aimed_at >= b.since - 0.1:  # 세움 → 뒤의 활이 쏨 → 내림이 한 박자
				b.volley = true
			if now - b.since >= DATA.plant_time or (b.volley and not (shot and shot.is_aiming()) and now - b.since >= DATA.plant_min):
				for s in b.shields:
					lower(s)
				if b.wall:  # 벽은 무너질 때까지 밀고 온다. 뒤의 졸병은 여기서 벽 옆으로 돌아 나와 싸운다
					for o in b.men.duplicate():
						if o.formation == null:
							b.leave(o)
					_to(b, Phase.MARCH, now)
				elif d > DATA.again_dist and b.planted < DATA.rounds:
					_to(b, Phase.MARCH, now)
				else:
					b.end(now, DATA.rest)


static func _to(b: ShieldBand, phase: Phase, now: float) -> void:
	b.phase = phase
	b.since = now


## 방패가 내려갔거나 옆·뒤로 돌아갔나. 하나가 무너지면 남은 방패가 잇고, 다 무너지면 뒤가 흩어진다. true = 이번 틱은 여기까지.
static func _opened(b: ShieldBand, p: Node2D, now: float) -> bool:
	var e := b.shields[0]
	var near := e  # 벽이면 영웅에게 가장 가까운 방패: 끝부터 하나씩 열린다
	for s in b.shields:
		if is_instance_valid(s) and s.global_position.distance_squared_to(p.global_position) < near.global_position.distance_squared_to(p.global_position):
			near = s
	var behind := near.global_position.distance_to(p.global_position) <= DATA.flank_dist and near.has_meta(ShieldBlock.FACE) \
		and not ShieldGrunt.is_down(near, now) and not ShieldBlock.blocking(near)
	if not behind or (b.wall and b.phase == Phase.GATHER):
		b.flank = -1.0
	elif b.flank < 0.0:
		b.flank = now
	elif now - b.flank >= DATA.flank_time:
		ShieldWall.fall(near, now)  # 돌아 들어온 보람: 방패가 무너진다
	for s in b.shields.duplicate():
		if not is_instance_valid(s) or s.health.is_dead() or s.is_stunned() or ShieldGrunt.is_down(s, now):
			b.lose(s, now)
	if b.shields.is_empty():
		b.scatter(p.global_position, now)
		return true
	return b.shields[0] != e


## 세운 방패를 든다.
static func lower(e: Enemy) -> void:
	if holding(e, EnemyAttack.now_sec()):
		e.remove_meta(&"pose")


## 방패를 땅에 세운다: 막는 자세 + 발밑 먼지 + 묵직한 소리.
static func plant(e: Enemy, now: float, secs: float) -> void:
	var sheet := e.data.sprite_sheet
	if sheet and sheet.has_anim(GUARD):
		e.set_meta(&"pose", [GUARD, now + secs])
	if e.reaction:
		e.reaction.jolt(Vector2.DOWN, 0.6)
	thud(e)


## 방패의 쿵: 세울 때, 무너질 때.
static func thud(e: Enemy) -> void:
	var f: Vector2 = e.get_meta(ShieldBlock.FACE, Vector2.DOWN)
	if DATA.dust:
		Feedback.vfx_burst(DATA.dust, e.global_position + f * e.body_radius * 0.6, f)
	if Feedback.instance:
		Feedback.instance.play(DATA.sound, 0.3)


## 대장전: 대장이 예고하는 동안 곁의 방패병은 제자리에 방패를 세우고 영웅을 막아선다 (자리는 BossRanks 그대로). 필살 큰 박자는 건드리지 않는다.
static func _guard_boss(e: Enemy, boss: Enemy, now: float) -> void:
	if boss.attack == null or boss.attack.state != EnemyAttack.State.WINDUP or BossBigBeat.active(boss) or e.attack == null or e.attack.is_busy() \
			or ShieldGrunt.is_down(e, now) or e.global_position.distance_to(boss.global_position) > DATA.boss_radius:
		return
	if holding(e, now):
		return
	plant(e, now, boss.attack.windup_left() + 0.2)


## 세워 둔 동안인가 (막는 자세).
static func holding(e: Enemy, now: float) -> bool:
	var m: Array = e.get_meta(&"pose", [])
	return m.size() == 2 and String(m[0]) == GUARD and now < float(m[1])


## 그림이 볼 쪽 (EnemySprite): 세워 둔 동안은 방패 든 어깨를 앞으로 반 칸 튼다 (방패가 옆이 아니라 몸 앞에). 막는 앞면(FACE)은 그대로.
## 벽에 선 동안은 틀지 않고 곧게: 방패가 옆 사람 앞을 덮어 한 줄로 이어진다.
static func look(e: Enemy, face: Vector2) -> Vector2:
	var b := band_of(e)
	if b and b.wall and b.shields.has(e):
		if absf(face.y) <= 0.6:
			return face
		var d: ShieldMarchData = DATA  # spot_of와 같은 까닭
		return Vector2.UP if face.y < 0.0 else Vector2.DOWN.rotated(deg_to_rad((d.wall_cells.get(e.data.id, Vector2i.ZERO) as Vector2i).y))
	return face.rotated(PI / 4.0) if e.has_meta(&"pose") and holding(e, EnemyAttack.now_sec()) else face


## 이 적의 걸음 (EnemySteer.chase). 무리가 아니면 INF. 빠르기는 제 걸음을 넘지 않는다.
static func velocity_of(e: Enemy) -> Vector2:
	var now := EnemyAttack.now_sec()
	var b := band_of(e)
	if b == null:
		return Vector2.ZERO if _boss() and DATA.cap(e) != 0 and ShieldGrunt.active(e) and holding(e, now) else Vector2.INF
	var p := MetaRef.valid(e.target) as Player
	if b.shields.is_empty() or (p == null and not (b.wall and MetaRef.valid(e.target))):
		return Vector2.INF
	var pace := e.move_speed * e.speed_scale()
	if b.shields.has(e):
		if b.wall:
			return ShieldWall.step(b, e, pace, now)
		return Vector2.ZERO if b.phase == Phase.PLANT else _way(e, e.global_position, p) * pace * (DATA.gather_pace if b.phase == Phase.GATHER or b.lags else 1.0)
	if _missed(b, now) > 0.4:  # 방패병이 기절했다 (제 틱이 멎음)
		b.scatter((MetaRef.valid(e.target) as Node2D).global_position, now)
		return Vector2.ZERO
	var to := spot_of(b, b.men.find(e)) - e.global_position
	return to.limit_length(1.0) * minf(pace, to.length() / 0.12)


## 뒤 자리: 방패에서 앞면 반대쪽.
static func spot_of(b: ShieldBand, i: int) -> Vector2:
	if b.wall:
		return ShieldWall.spot(b, i)
	var s := b.shields[0]
	var f: Vector2 = s.get_meta(ShieldBlock.FACE, Vector2.DOWN)
	var d: ShieldMarchData = DATA  # 상수에서 바로 읽으면 --import 때 분석기가 null로 접어 Parse Error
	var at: Vector2 = d.spots[clampi(i, 0, d.spots.size() - 1)]
	return s.global_position - f * at.x + f.orthogonal() * at.y


## 나아갈 쪽: 영웅에게. 어려움부터는 영웅이 걷는 앞길로.
static func _way(e: Enemy, from: Vector2, p: Player) -> Vector2:
	var way := (p.global_position - from).normalized()
	for t in EnemyTraits.active(e):
		if t.kind == EnemyTraitData.Kind.BLOCK_PATH:
			way = ReadMoves.block_path(e, way, t)
	return way


static func _trails(b: ShieldBand) -> bool:
	for i in b.men.size():
		if b.men[i].global_position.distance_to(spot_of(b, i)) > DATA.lag:
			return true
	return false
