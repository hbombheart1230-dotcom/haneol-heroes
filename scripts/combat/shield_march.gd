class_name ShieldMarch
extends RefCounted
## 방패 무리 (38 앞, 사용자 12-29 "방패병들도 전술이 안보여"): 방패병(ShieldGrunt.blocks_dash)이 가까운 졸병이나 활·총 둘셋을 뒤에 숨기고 다가와,
## 영웅 앞에서 방패를 쿵 세운다. 활·총은 숨어서도 제 줄의 박자에 쏜다. 옆·뒤로 돌거나 센 타·앞면 여섯 번으로 방패가 내려가면 뒤가 움찔하며 흩어진다.
##   모임 → 전진 → 세움 → (멀면 한 번 더) → 풀림: 졸병은 제 차례(GruntSquads)로 돌아가 싸운다.
## 뒤에 있는 동안 졸병은 치지 않는다. 무리 고르기는 방패병마다 look_gap초에 한 번, 나머지는 제 무리만 본다. 난수 없음.
## 어려움부터 길막기(전진할 때 영웅 앞길로)와 내닫기 막기, 지옥은 방패 둘이 나란히 번갈아 전진.

enum Phase { GATHER, MARCH, PLANT }
const DATA := preload("res://data/combat/shield_march.tres")
const REST := &"shield_march_rest"
const LOOK := &"shield_march_look"
const GUARD := "guard"


class Band:
	var shields: Array[Enemy] = []
	var men: Array[Enemy] = []
	var phase := Phase.GATHER
	var since := 0.0
	var clock := 0.0  # 이 무리의 누군가가 마지막으로 움직인 시각
	var missed := 0.0  # 다른 이는 움직이는데 앞 방패만 멎어 있던 시간 (모두 같이 멎은 동안은 세지 않는다)
	var planted := 0
	var volley := false  # 세운 뒤 뒤의 활·총이 겨눴다
	var flank := -1.0
	var off := -1.0  # 앞 방패가 화면 밖으로 나간 시각


static var _of: Dictionary = {}  # 적 번호 → Band


static func clear() -> void:
	_of.clear()


static func band_of(e: Enemy) -> Band:
	return _of.get(e.get_instance_id())


static func bound(e: Enemy) -> bool:
	return not _of.is_empty() and _of.has(e.get_instance_id())


## 방패병이 매 틱 (ShieldGrunt.tick). 무리가 있으면 돌리고, 없으면 가끔 찾는다.
static func tick(e: Enemy, now: float) -> void:
	if not DATA.on or not e.data.behaviour.blocks_dash or e.formation or not e.is_inside_tree():
		return
	if DATA.cap(e) == 0:
		return ShieldPose.tick(e, now, DATA)
	var b := band_of(e)
	if b:
		if b.shields[0] == e:
			_seen(b, now)
			_run(b, now)
		elif _missed(b, now) > DATA.mate_after:  # 앞 방패의 제 틱이 멎음 (기절·뜸·얼음): 남은 방패가 잇는다
			_lose(b, b.shields[0], now)
			_seen(b, now)
			_run(b, now)
		return
	var boss := _boss()
	if boss:
		_guard_boss(e, boss, now)
	elif now >= float(e.get_meta(LOOK, -INF)):
		e.set_meta(LOOK, now + DATA.look_gap)
		_form(e, now)


static func _seen(b: Band, now: float) -> void:
	b.clock = now
	b.missed = 0.0


static func _missed(b: Band, now: float) -> float:
	b.missed += minf(now - b.clock, 0.05)
	b.clock = now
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
	if not _free(e, now) or DATA.full(e, _of):
		return
	var b := Band.new()
	b.shields.append(e)
	var near: Array[Enemy] = []
	var mate: Enemy = null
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
		elif e.difficulty_mode >= DATA.pair_mode and d <= DATA.pair_radius and ShieldGrunt.active(o) and o.data.behaviour.blocks_dash and _free(o, now) \
				and (mate == null or d < mate.global_position.distance_to(e.global_position)):
			mate = o
	near.append_array(_archers(e))
	near.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(e.global_position) < y.global_position.distance_squared_to(e.global_position))
	b.men.assign(near.slice(0, DATA.men_max))
	if b.men.size() < DATA.men_min:
		return
	if mate:
		b.shields.append(mate)
	b.since = now
	_seen(b, now)
	for o: Enemy in b.shields + b.men:
		_of[o.get_instance_id()] = b
		if o.formation or o.brain == null:
			continue
		GruntSquads.forget(o.brain.id)
		AttackTokens.release(o.brain.id)
		o.brain.on_ring = false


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
static func _run(b: Band, now: float) -> void:
	var e := b.shields[0]
	var p := MetaRef.valid(e.target) as Player
	for o in b.men.duplicate():
		if not is_instance_valid(o) or o.health.is_dead() or o.launch.active():
			_leave(b, o)
	if p == null or p.is_dead() or _boss() or b.men.is_empty():
		_end(b, now, DATA.rest)
		return
	var d := e.global_position.distance_to(p.global_position)
	if not OffscreenCatchup.is_off(e.get_viewport(), e.global_position, 0.0):
		b.off = -1.0
	elif b.off < 0.0:
		b.off = now
	if d > DATA.lost or (b.off >= 0.0 and now - b.off >= DATA.off_time):  # 영웅이 떠났다: 풀어 주어 저마다 따라붙는다 (OffscreenCatchup)
		_end(b, now, DATA.rest)
		return
	if _opened(b, p, now):
		return
	for o in b.men:
		if o.formation == null:
			o.attack.hold(0.1)  # 졸병은 뒤에 있는 동안 치지 않는다
	match b.phase:
		Phase.GATHER:
			if now - b.since >= DATA.gather_time or d <= DATA.plant_dist:
				_to(b, Phase.MARCH, now)
		Phase.MARCH:
			var line := _line_of(b)
			if d <= DATA.plant_dist or now - b.since >= DATA.march_max or (line and line.is_aiming() and d <= DATA.plant_far):
				_to(b, Phase.PLANT, now)
				b.planted += 1
				for s in b.shields:
					plant(s, now, DATA.plant_time)
				b.volley = line != null and line.is_aiming()
		Phase.PLANT:
			var shot := _line_of(b)
			if shot and shot.aimed_at >= b.since - 0.1:  # 세움 → 뒤의 활이 쏨 → 내림이 한 박자
				b.volley = true
			if now - b.since >= DATA.plant_time or (b.volley and not (shot and shot.is_aiming()) and now - b.since >= DATA.plant_min):
				for s in b.shields:
					_lower(s)
				if d > DATA.again_dist and b.planted < DATA.rounds:
					_to(b, Phase.MARCH, now)
				else:
					_end(b, now, DATA.rest)


static func _to(b: Band, phase: Phase, now: float) -> void:
	b.phase = phase
	b.since = now


## 방패가 내려갔거나 옆·뒤로 돌아갔나. 하나가 무너지면 남은 방패가 잇고, 다 무너지면 뒤가 흩어진다.
static func _opened(b: Band, p: Player, now: float) -> bool:
	var e := b.shields[0]
	var behind := e.global_position.distance_to(p.global_position) <= DATA.flank_dist and e.has_meta(ShieldBlock.FACE) \
		and not ShieldGrunt.is_down(e, now) and not ShieldBlock.blocking(e)
	if not behind:
		b.flank = -1.0
	elif b.flank < 0.0:
		b.flank = now
	elif now - b.flank >= DATA.flank_time:
		ShieldGrunt.drop(e, now, e.data.behaviour.heavy_break_time)  # 돌아 들어온 보람: 방패가 무너진다
	for s in b.shields.duplicate():
		if not is_instance_valid(s) or s.health.is_dead() or s.is_stunned() or ShieldGrunt.is_down(s, now):
			_lose(b, s, now)
	if b.shields.is_empty():
		_scatter(b, p.global_position, now)
		return true
	return b.shields[0] != e


## 방패 하나가 무리에서 빠진다.
static func _lose(b: Band, s: Enemy, now: float) -> void:
	b.shields.erase(s)
	b.flank = -1.0
	if is_instance_valid(s):
		_lower(s)
		_of.erase(s.get_instance_id())
		s.set_meta(REST, now + DATA.broken_rest)


## 뒤에 숨었던 무리가 움찔하며 물러난다 (TroopFlinch와 같은 몸짓·같은 잠금).
static func _scatter(b: Band, hero: Vector2, now: float) -> void:
	var d := TroopFlinch.data()
	var men: Array[Enemy] = b.men.duplicate()
	_end(b, now, DATA.broken_rest)
	for o in men:
		if is_instance_valid(o) and not o.health.is_dead() and not o.is_stunned():
			TroopFlinch.flinch(o, hero, now, d)


static func _leave(b: Band, o: Variant) -> void:
	b.men.erase(o)
	if is_instance_valid(o):
		_of.erase((o as Enemy).get_instance_id())


static func _end(b: Band, now: float, rest: float) -> void:
	for s in b.shields:
		if is_instance_valid(s):
			_lower(s)  # 세운 채 풀리면 미끄러지지 않게
			s.set_meta(REST, now + rest)
	for id: int in _of.keys():
		if _of[id] == b:
			_of.erase(id)
	b.men.clear()
	b.shields.clear()


## 방패병이 쓰러졌다 (TroopFlinch.on_died): 제 틱이 멎으므로 여기서 푼다.
static func fell(e: Enemy) -> void:
	var b := band_of(e)
	if b == null:
		return
	_of.erase(e.get_instance_id())
	if not b.shields.has(e):
		b.men.erase(e)
		return
	b.shields.erase(e)
	b.flank = -1.0
	if b.shields.is_empty():
		var p := MetaRef.valid(e.target) as Node2D
		_scatter(b, p.global_position if p else e.global_position, EnemyAttack.now_sec())


## 죽지 않고 치워졌다 (Enemy._exit_tree: 멀리 남은 적 치우기·수명). 흩어짐 없이 푼다.
static func gone(e: Enemy) -> void:
	var b := band_of(e)
	if b == null:
		return
	_of.erase(e.get_instance_id())
	b.men.erase(e)
	if b.shields.has(e):
		b.shields.erase(e)
		b.flank = -1.0
		if b.shields.is_empty():
			_end(b, EnemyAttack.now_sec(), DATA.rest)


## 뒤에 숨은 활·총의 줄 (없으면 null).
static func _line_of(b: Band) -> FormationBrain:
	for o in b.men:
		if o.formation and not o.formation.is_over():
			return o.formation
	return null


## 세운 방패를 든다.
static func _lower(e: Enemy) -> void:
	if holding(e, EnemyAttack.now_sec()):
		e.remove_meta(&"pose")


## 방패를 땅에 세운다: 막는 자세 + 발밑 먼지 + 묵직한 소리.
static func plant(e: Enemy, now: float, secs: float) -> void:
	var sheet := e.data.sprite_sheet
	if sheet and sheet.has_anim(GUARD):
		e.set_meta(&"pose", [GUARD, now + secs])
	if e.reaction:
		e.reaction.jolt(Vector2.DOWN, 0.6)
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
static func look(e: Enemy, face: Vector2) -> Vector2:
	return face.rotated(PI / 4.0) if e.has_meta(&"pose") and holding(e, EnemyAttack.now_sec()) else face


## 이 적의 걸음 (EnemySteer.chase). 무리가 아니면 INF. 빠르기는 제 걸음을 넘지 않는다.
static func velocity_of(e: Enemy) -> Vector2:
	var now := EnemyAttack.now_sec()
	var b := band_of(e)
	if b == null:
		return Vector2.ZERO if _boss() and DATA.cap(e) != 0 and ShieldGrunt.active(e) and holding(e, now) else Vector2.INF
	var p := MetaRef.valid(e.target) as Player
	if p == null or b.shields.is_empty():
		return Vector2.INF
	var pace := e.move_speed * e.speed_scale()
	var i := b.shields.find(e)
	if i >= 0:
		return _shield_step(b, e, i, p, pace, now)
	if _missed(b, now) > 0.4:  # 방패병이 기절했다 (제 틱이 멎음)
		_scatter(b, p.global_position, now)
		return Vector2.ZERO
	var to := spot_of(b, b.men.find(e)) - e.global_position
	return to.limit_length(1.0) * minf(pace, to.length() / 0.12)


## 뒤 자리: 방패(둘이면 가운데)에서 앞면 반대쪽.
static func spot_of(b: Band, i: int) -> Vector2:
	var mid := Vector2.ZERO
	for s in b.shields:
		mid += s.global_position
	mid /= b.shields.size()
	var f: Vector2 = b.shields[0].get_meta(ShieldBlock.FACE, Vector2.DOWN)
	var d: ShieldMarchData = DATA  # 상수에서 바로 읽으면 --import 때 분석기가 null로 접어 Parse Error
	var at: Vector2 = d.spots[clampi(i, 0, d.spots.size() - 1)]
	return mid - f * at.x + f.orthogonal() * at.y


static func _shield_step(b: Band, e: Enemy, i: int, p: Player, pace: float, now: float) -> Vector2:
	if b.phase == Phase.PLANT:
		return Vector2.ZERO
	var way := (p.global_position - e.global_position).normalized()
	for t in EnemyTraits.active(e):  # 어려움부터: 영웅이 걷는 앞길로
		if t.kind == EnemyTraitData.Kind.BLOCK_PATH:
			way = ReadMoves.block_path(e, way, t)
	var k := 1.0
	if b.phase == Phase.GATHER or _trails(b):
		k = DATA.gather_pace
	if b.shields.size() < 2:
		return way * pace * k
	# 나란히 번갈아: 한쪽이 내딛는 동안 다른 쪽은 세우고 선다. 옆 사이는 늘 맞춘다.
	var o := b.shields[1 - i]
	var off := e.global_position - o.global_position
	var side := way.orthogonal()
	var gap := off.dot(side)
	var want := DATA.pair_gap * (1.0 if gap >= 0.0 else -1.0)
	var turn := int((now - b.since) / DATA.pair_step) % 2 == i
	var go := way * float(turn and off.dot(way) < DATA.pair_lead)
	return (go + side * clampf((want - gap) / 40.0, -1.0, 1.0) * 0.6).limit_length(1.0) * pace * k


static func _trails(b: Band) -> bool:
	for i in b.men.size():
		if b.men[i].global_position.distance_to(spot_of(b, i)) > DATA.lag:
			return true
	return false
