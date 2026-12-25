class_name FoePairMoves
extends RefCounted
## 협공의 종류 (FoePairMoveData, 사용자 12-25): 앞뒤 가위 · 방패와 활 · 번갈아 돌진. 짝·쉼·외침·깨짐은 FoePairs, 여기는 자리 잡기와 차례.
##   앞뒤 가위: 하나가 앞을 막고 짧게 → 떨어진 순간 뒤로 돈 쪽이 처음 겨눈 그 줄로 좁게. 물러나면 뒤에 걸리고, 옆으로 한 번 피하면 둘 다 빗나간다.
##   방패와 활: 쏘는 적이 물러나고, 막는 적이 그 사이에 떨어져 서서 영웅을 따라 돌며 막고, 쏘는 적이 길게 겨눈다. 휘청이게 하면 (보통은 돌아가도) 겨눔이 끊기고 쏘는 쪽이 머뭇거린다.
##   번갈아 돌진: 기마 둘이 다른 각도에서. 첫 돌진이 끝나고 gap초 뒤 다음 예고 (돌진은 화면에 하나).
## 고르기: 두 적의 종류로 맞는 것 가운데 지난번 다음 것부터 차례로 (난수 없음) — 맞는 것이 둘 이상이면 같은 협공이 잇달지 않는다.

## 자리로 뛰는 중 [갈 곳, 빠르기, 영웅에게서 떨어질 거리, 영웅의 걸음을 더하나] — EnemyTraits.adjust가 걸음을 이것으로 바꾼다.
const GOAL := &"foe_pair_goal"


## 새 물결의 첫 협공은 이 판에서 가장 덜 외친 종류 (같은 수면 지난번 다음 차례) — 3물결에서 본 것이 4물결에서 되풀이되지 않게 (메인 12-25).
## 다음 협공: [종류 (null = 몰고 기다렸다 치기), 몰이와 짝을 바꾸나, 차례 번호].
static func pick(p: FoePairs) -> Array:
	var all := p.data.moves
	var n := all.size()
	var wave := p.sp.waves.index if p.sp.waves else -1
	var fresh := wave != p.pick_wave
	p.pick_wave = wave
	var best: Array = []
	if FoePairLadder.gentle(p) and p.only < 0:  # 첫 전장의 보통: 가장 쉬운 것 (맞는 첫 종류, 없으면 몰이)
		for k: int in p.data.calm_kinds:
			var easy := _option(p, k)
			if not easy.is_empty():
				return easy
		return [FoePairLadder.herd(p), false, n]
	for i in range(1, n + 2):
		var k := (p.last + i) % (n + 1)
		if p.only >= 0 and k != p.only:
			continue
		var one := _option(p, k)
		if one.is_empty():
			continue
		if not fresh:
			return one
		if best.is_empty() or int(p.calls.get(k, 0)) < int(p.calls.get(best[2], 0)):
			best = one
	return best if not best.is_empty() else [FoePairLadder.herd(p), false, n]


## 차례 번호 k의 협공을 지금 할 수 있으면 pick의 답 꼴로, 아니면 빈 배열.
static func _option(p: FoePairs, k: int) -> Array:
	if k == p.data.moves.size():
		return [FoePairLadder.herd(p), false, k]
	var m := p.data.moves[k]
	if fits(m, p.herder, p.waiter) and _room(p, m, p.waiter):
		return [m, false, k]
	if fits(m, p.waiter, p.herder) and _room(p, m, p.herder):
		return [m, true, k]
	return []


## 이 두 적이 이 협공을 할 수 있나 (a 먼저·막는 쪽, b 뒤에 치는 쪽).
static func fits(m: FoePairMoveData, a: Enemy, b: Enemy) -> bool:
	match m.kind:
		FoePairMoveData.Kind.PINCER:
			return not ranged(a) and not b.data.is_boss
		FoePairMoveData.Kind.SHIELD:
			return guards(a) and not a.data.is_boss and ranged(b)
		FoePairMoveData.Kind.RUSH:
			return m.mounts.has(String(a.data.id)) and m.mounts.has(String(b.data.id))
	return false


## 지금 자리에서 할 수 있나: 영웅이 이미 쏘는 적 곁이면 방패를 세울 틈이 없고, 등 뒤가 벽이면 앞뒤로 못 선다.
static func _room(p: FoePairs, m: FoePairMoveData, b: Enemy) -> bool:
	var hero := MetaRef.valid(p.sp.target) as Node2D
	if hero and m.kind == FoePairMoveData.Kind.PINCER:  # 영웅 등 뒤가 벽이면 뒤로 돌 자리가 없다: 외치고 못 하는 일이 되풀이되지 않게 다른 협공으로 (독립 검토 12-26)
		var off := (p.waiter if b == p.herder else p.herder).global_position - hero.global_position
		off.x *= m.axis_x
		var spot := hero.global_position - off.normalized() * m.back_dist
		return p.sp.bounded(spot).distance_to(spot) <= m.near_px
	return m.kind != FoePairMoveData.Kind.SHIELD or hero == null or b.global_position.distance_to(hero.global_position) >= m.room_px


## 멀리서 쏘는 적 (칼도 쓰고 쏘기도 하는 적은 아님).
static func ranged(e: Enemy) -> bool:
	return e.data.preferred_range > 0.0 and FoePairs.shot_of(e) != null


## 앞을 막는 적 (EnemyBehaviourData.front_guard_deg).
static func guards(e: Enemy) -> bool:
	return e.data.behaviour != null and e.data.behaviour.front_guard_deg > 0.0


## 협공 중에도 묶이는 쪽: 방패와 활의 막는 적 (휘청이게 하면 겨눔이 끊긴다).
static func open_to_stun(p: FoePairs, e: Enemy) -> bool:
	return p.move != null and p.move.kind == FoePairMoveData.Kind.SHIELD and e == p.herder


## 외침 순간: 앞뒤 축을 정하고 뒤로 도는 쪽은 바로 뛴다.
static func begin(p: FoePairs, hero: Node2D) -> void:
	p.beat = 1
	p.stumble = 0
	var off := p.herder.global_position - hero.global_position
	if p.move.kind == FoePairMoveData.Kind.PINCER:
		off.x *= p.move.axis_x
	elif p.move.kind == FoePairMoveData.Kind.SHIELD:  # 쏘는 적이 있던 쪽으로 물러난다. 세로 화면: 옆으로는 자리가 좁아 눕지 않고 위아래로
		off = retreat_dir(p.waiter.global_position - hero.global_position)
	p.axis = off.normalized() if off.length_squared() > 0.01 else Vector2.UP
	if p.move.kind == FoePairMoveData.Kind.HERD:  # 외침 동안 짝은 제자리 (보통과 같음)
		return
	p.herder.set_meta(BossPilsalAnswer.STAND, true)
	_to(p, p.waiter, back_spot(p, hero))


## 순수: 쏘는 적이 물러날 쪽. 위면 비스듬히 (곧장 위는 체력 막대에 몸이 가린다), 아래면 되도록 곧게 (옆은 자리가 좁다).
static func retreat_dir(off: Vector2) -> Vector2:
	if off.y < -absf(off.x) * 0.3:
		return Vector2(-1.0 if off.x < 0.0 else 1.0, -1.0).normalized()
	return Vector2(off.x, maxf(absf(off.y), maxf(absf(off.x) * 1.3, 1.0))).normalized()


static func tick(p: FoePairs, hero: Node2D, delta: float) -> void:
	var m := p.move
	FoePairLadder.body_light(p)
	if m.kind == FoePairMoveData.Kind.HERD and p.step == FoePairs.Step.CALL:
		FoePairHerd.tick(p, hero)
		if p.step == FoePairs.Step.HERD:
			p.spot = hero.global_position
			p.axis = -p.herder.attack.aim_dir
			FoePairLadder.line_up(p, hero)
		return
	match p.step:
		FoePairs.Step.CALL:
			_hold(p)
			_to(p, p.waiter, back_spot(p, hero))
			if p.left <= 0.0:
				p.step = FoePairs.Step.PLACE
				p.left = m.place_max
				FoePairLadder.line_up(p, hero)
		FoePairs.Step.PLACE:
			_hold(p)
			_place(p, hero)
			if m.kind == FoePairMoveData.Kind.SHIELD and p.waiter.global_position.distance_to(hero.global_position) < m.room_px * 0.8:
				p.delay()  # 방패가 서기 전에 영웅이 붙었다: 서서 맞지 않고 그만둔다
			elif placed(p, hero) and quiet(p):
				_first(p, hero)
			elif p.left <= 0.0 and not FoePairHerd.instead(p, hero):
				p.delay()
		FoePairs.Step.HERD:
			p.waiter.attack.hold(0.3)
			var again := FoePairLadder.reaims(p) and m.kind != FoePairMoveData.Kind.RUSH  # 번갈아 돌진은 비킨 쪽으로 돌아가는 것으로 (GAP)
			if again:
				FoePairLadder.follow(p, hero)
			if p.struck(p.herder):
				p.restore_first()
				if again:
					FoePairLadder.turn(p, 2)  # 어려움부터: 처음 줄이 아니라 내린 자리로
				elif m.kind == FoePairMoveData.Kind.RUSH:
					p.step = FoePairs.Step.GAP
					p.left = m.gap
				else:
					_second(p, hero, p.spot)
			elif p.herder.attack.state == EnemyAttack.State.READY:
				p.delay()
		FoePairs.Step.GAP:
			_hold(p)
			_to(p, p.waiter, back_spot(p, hero))
			if p.herder.is_charging():
				p.left = m.gap
			elif p.left <= 0.0 and apart(p, hero, m.angle_min) and _seen(p, p.waiter) and quiet(p) and FoePairLadder.on_dodged_side(p, hero):
				_second(p, hero, Vector2.INF)
			elif p.left <= -m.place_max:
				p.delay()
		FoePairs.Step.TURN, FoePairs.Step.THIRD:
			FoePairLadder.tick(p, hero)
		FoePairs.Step.AMBUSH:
			p.herder.attack.hold(0.1)  # 막는 적·먼저 친 적은 이 예고가 끝날 때까지 새로 치지 않는다 (촬영에서 막는 적이 돌진해 겨눔이 제풀에 끊겼다)
			var shield := m.kind == FoePairMoveData.Kind.SHIELD
			if shield and p.beat == 1 and FoePairLadder.reaims(p) and (p.struck(p.waiter) or FoePairLadder.went_around(p, hero)):
				if p.waiter.attack.state == EnemyAttack.State.WINDUP:
					p.waiter.attack.cancel()
				p.restore_second()
				FoePairLadder.turn(p, 2)  # 어려움부터: 막았든 돌아갔든 간 쪽으로 한 번 더
			elif p.struck(p.waiter) and FoePairLadder.has_third(p):
				p.restore_second()
				FoePairLadder.turn(p, 3)
			elif p.struck(p.waiter):
				p.finish()
			elif p.waiter.attack.state == EnemyAttack.State.READY:
				p.delay()
			elif shield:
				if guard_lost(p, hero) if p.beat == 1 else FoePairLadder.shoved(p, delta):  # 다시 겨눌 때는 돌아가는 것으로는 안 끊긴다 (push_px 밀려나면 끊기지만 정예는 무거워 답이 못 된다)
					p.break_by_hero()
				else:
					_turn_guard(p, hero, delta)


static func _hold(p: FoePairs) -> void:
	p.waiter.attack.hold(0.3)
	p.herder.attack.hold(0.1)


static func _place(p: FoePairs, hero: Node2D) -> void:
	match p.move.kind:
		FoePairMoveData.Kind.PINCER:
			_to(p, p.herder, _in_view(p, hero.global_position + p.axis * p.move.front_dist))
			_to(p, p.waiter, back_spot(p, hero))
		FoePairMoveData.Kind.SHIELD:
			_to(p, p.waiter, back_spot(p, hero))
			_to(p, p.herder, guard_spot(p, hero))
		FoePairMoveData.Kind.RUSH:
			_to(p, p.waiter, back_spot(p, hero))
			if p.herder.global_position.distance_to(hero.global_position) > p.move.first.length - p.move.near_px:  # 돌진이 닿는 데까지 다가선다
				_to(p, p.herder, _in_view(p, hero.global_position + p.axis * p.move.back_dist))


## 짝이 아닌 적장의 예고나 돌진이 없나 (외치기 전에 시작한 것이 남아 있으면 끝나기를 기다린다: 큰 예고·돌진은 한 번에 하나).
static func quiet(p: FoePairs) -> bool:
	for c in p.sp.get_children():
		var o := c as Enemy
		if o and o != p.herder and o != p.waiter and o.attack and CommanderSpacing.spaces(o) and not o.health.is_dead() \
				and (o.attack.state == EnemyAttack.State.WINDUP or o.is_charging()):
			return false
	return true


## 다 섰나 (이제 예고를 그려도 되나): 둘 다 화면 안이고 제자리·제 각.
static func placed(p: FoePairs, hero: Node2D) -> bool:
	var m := p.move
	if not _seen(p, p.herder) or not _seen(p, p.waiter):
		return false
	var a := p.herder.global_position.distance_to(hero.global_position)
	var b := p.waiter.global_position.distance_to(hero.global_position)
	match m.kind:
		FoePairMoveData.Kind.PINCER:
			return a <= m.front_dist + m.near_px and b >= m.keep_px and b <= m.back_dist + m.near_px * 2.0 and apart(p, hero, m.angle_min)
		FoePairMoveData.Kind.SHIELD:
			return b >= m.min_range and p.herder.global_position.distance_to(guard_spot(p, hero)) <= m.near_px
		FoePairMoveData.Kind.RUSH:
			return a <= m.first.length - m.near_px and b >= m.keep_px and apart(p, hero, m.angle_min)
	return false


## 두 적이 영웅에게서 볼 때 deg도 넘게 벌어졌나.
static func apart(p: FoePairs, hero: Node2D, deg: float) -> bool:
	var a := p.herder.global_position - hero.global_position
	if p.step == FoePairs.Step.GAP:
		a = p.axis  # 첫 돌진이 온 쪽
	return absf(a.angle_to(p.waiter.global_position - hero.global_position)) >= deg_to_rad(deg)


## 뒤에 치는 쪽의 자리: 앞뒤 가위는 영웅 너머 뒤, 번갈아 돌진은 첫 기마와 옆으로 벌어진 쪽 (지금 있는 쪽으로).
static func back_spot(p: FoePairs, hero: Node2D) -> Vector2:
	var m := p.move
	if m.kind == FoePairMoveData.Kind.PINCER:
		return _in_view(p, hero.global_position - p.axis * m.back_dist)
	if m.kind == FoePairMoveData.Kind.SHIELD:
		return _in_view(p, hero.global_position + p.axis * m.back_dist)
	var now := p.axis.angle_to(p.waiter.global_position - hero.global_position)
	var side := 1.0 if now >= 0.0 else -1.0
	if p.step == FoePairs.Step.GAP and FoePairLadder.reaims(p):
		var dodged := FoePairLadder.dodged_side(p, hero)
		if dodged != 0.0 and dodged != side:  # 비킨 쪽으로 건너간다
			side = dodged
			now = 0.0
	var turn := maxf(absf(now), deg_to_rad(m.angle_min + 15.0))
	return _in_view(p, hero.global_position + p.axis.rotated(turn * side) * m.back_dist)


## 막는 쪽의 자리: 쏘는 적과 영웅 사이, 쏘는 적 앞.
static func guard_spot(p: FoePairs, hero: Node2D) -> Vector2:
	var to := hero.global_position - p.waiter.global_position
	return p.waiter.global_position + to.limit_length(p.move.guard_dist)


## 겨누는 동안: 방패가 쏘는 적을 축으로 영웅 쪽을 따라 돈다 (guard_turn도/초까지).
static func _turn_guard(p: FoePairs, hero: Node2D, delta: float) -> void:
	var top := deg_to_rad(p.move.guard_turn) * delta
	p.axis = p.axis.rotated(clampf(p.axis.angle_to(hero.global_position - p.waiter.global_position), -top, top))
	p.axis = p.axis.normalized() * move_toward(p.axis.length(), p.move.guard_dist, 120.0 * delta)  # 덜 벌어진 채 겨누기 시작했으면 마저 벌린다
	p.spot = p.waiter.global_position + p.axis
	_to(p, p.herder, p.spot, false)


static func pushed(p: FoePairs) -> bool:
	return p.herder.global_position.distance_to(p.spot) > p.move.push_px


static func guard_lost(p: FoePairs, hero: Node2D) -> bool:
	return pushed(p) or passed(hero.global_position, p.spot, p.waiter.global_position, p.move.around_deg)


## 순수: 영웅이 방패를 돌아갔나 (쏘는 적 코앞까지 파고들었거나 — 방패 앞으로 곧장 걸어든 것은 아님 —, 방패에서 deg도 넘게 벗어남).
static func passed(hero: Vector2, guard: Vector2, shooter: Vector2, deg: float) -> bool:
	var h := hero - shooter
	var g := guard - shooter
	return h.length() <= g.length() * 0.5 or absf(g.angle_to(h)) > deg_to_rad(deg)


static func _first(p: FoePairs, hero: Node2D) -> void:
	clear(p.herder)
	clear(p.waiter)
	p.waiter.set_meta(BossPilsalAnswer.STAND, true)
	if p.move.kind == FoePairMoveData.Kind.SHIELD:
		p.spot = p.herder.global_position
		p.axis = p.spot - p.waiter.global_position  # 여기서부터는 쏘는 적 → 방패
		p.herder.set_meta(BossPilsalAnswer.STAND, true)
		_second(p, hero, Vector2.INF)
		return
	p.spot = hero.global_position
	FoePairLadder.line_up(p, hero)
	if p.move.kind == FoePairMoveData.Kind.RUSH:
		p.axis = hero.global_position.direction_to(p.herder.global_position)
	if not p.start_first(p.sized(p.move.first, p.herder), hero):
		p.delay()


## 뒤에 치는 쪽의 예고. at이 있으면 그 자리로 겨눈다 (앞뒤 가위: 처음 겨눈 줄 — 옆으로 피한 영웅을 다시 쫓지 않는다).
static func _second(p: FoePairs, hero: Node2D, at: Vector2) -> void:
	clear(p.waiter)
	var d := aimed(p, p.waiter) if ranged(p.waiter) else p.sized(p.move.second, p.waiter)
	if not _seen(p, p.waiter) or not p.start_second(d, hero, at):
		p.delay()
		return
	p.waiter.attack.fan_count = 1  # 부채 화살 (어려움)이어도 이 한 발은 한 줄


## 쏘는 적의 한 발: 제 쏘기 그대로 (탄·불꽃·소리), 이어 쏘기 없이 길게 겨눈다.
static func aimed(p: FoePairs, e: Enemy) -> EnemyAttackData:
	var src := FoePairs.shot_of(e)
	var again := p.beat == 2 and p.move.aim_again > 0.0
	var key := [src, p.move, again]
	if not p.made.has(key):
		var c := src.duplicate() as EnemyAttackData
		c.windup = p.move.aim_again if again else p.move.aim_time
		c.damage = roundi(src.damage * p.move.shot_mult)
		c.track = p.move.track
		c.follow_up = null
		c.chain_restart = false
		c.volley = false
		c.shot_count = 1
		c.kite_while_aiming = 0.0
		c.set_meta(FoePairs.MINE, true)
		p.made[key] = c
	return p.made[key]


static func _seen(p: FoePairs, e: Enemy) -> bool:
	return FightSense.on_screen(p.sp, e.global_position) != 0


static func _in_view(p: FoePairs, at: Vector2) -> Vector2:
	if FightSense.on_screen(p.sp, at) < 0:
		return at
	var half := p.sp.view_half() - Vector2.ONE * p.move.view_pad
	var c := CameraView.center(p.sp.get_viewport().get_camera_2d())
	return at.clamp(c - half, c + half)


static func _to(p: FoePairs, e: Enemy, at: Vector2, with_hero: bool = true) -> void:
	e.remove_meta(BossPilsalAnswer.STAND)
	e.set_meta(GOAL, [at, p.move.run_speed, p.move.keep_px, with_hero])


static func clear(e: Enemy) -> void:
	e.remove_meta(GOAL)
	e.remove_meta(BossPilsalAnswer.STAND)


## EnemyTraits.adjust: 자리로 뛰는 걸음 (영웅을 뚫고 가지 않고 둘레로 돈다).
static func walk(e: Enemy) -> Vector2:
	var g: Array = e.get_meta(GOAL)
	var hero := MetaRef.valid(e.target) as Node2D
	var from := hero.global_position if hero else e.global_position + Vector2(9999, 0)
	var p := hero as Player
	return chase(path(e.global_position - from, (g[0] as Vector2) - from, float(g[2])), p.velocity if p and g[3] else Vector2.ZERO, float(g[1])) * e.speed_scale()


## 순수: 영웅이 v로 뛰는 동안 영웅에서 볼 때 way 쪽으로 가는 걸음 (빠르기 top 안에서) — 뛰는 영웅의 앞뒤에도 선다.
static func chase(way: Vector2, v: Vector2, top: float) -> Vector2:
	v = v.limit_length(top * 0.95)
	var d := way.normalized()
	var on := v.dot(d)
	return v + way * (sqrt(on * on - v.length_squared() + top * top) - on)


## 순수: me에서 at으로 가는 쪽 (둘 다 영웅에서, 길이 0~1). 곧은 길이 영웅 keep 안을 지나면 둘레로 돈다.
static func path(me: Vector2, at: Vector2, keep: float) -> Vector2:
	var left := at - me
	var dist := left.length()
	if dist < 4.0:
		return Vector2.ZERO
	var v := left / dist
	var turn := me.angle_to(at)
	if absf(turn) > 0.5 and me.length() > 1.0 and Geometry2D.get_closest_point_to_segment(Vector2.ZERO, me, at).length() < keep:
		var out := me.normalized()
		return (out.orthogonal() * -signf(turn) + out * clampf((maxf(keep, at.length()) - me.length()) / 60.0, -1.0, 1.0)).normalized()
	return v * clampf(dist / 12.0, 0.35, 1.0)
