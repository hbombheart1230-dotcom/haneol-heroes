class_name CommanderMovesActs
extends RefCounted
## 적장 행동 넷 (CommanderMoves가 부른다, 적장일 때만). 수는 CommanderMovesRow·CommanderMovesData.
##   D 기 모으기 끊기: 모으기를 읽으면 대기를 d_wait로, 작은 공격이 있으면 그것으로 (d_small), 사거리 밖이면 다가감 (d_approach).
##   A 끝 무렵 피하기: 큰 기술 자리(HeroThreat) 또는 4타 마무리 고리(영웅 둘레)를 읽고 티 뒤 한 걸음 바깥으로 (a_px, step_time).
##   B 마지막 내닫기 칸 벌주기: 영웅 내닫기 칸이 0이 된 순간을 읽고 대기를 b_wait로 (작은 공격 b_small).
##   C 사거리 끝 지키기: 제 공격 쿨이 길게 남으면 c_share 몫으로 영웅 평타 사거리 + c_margin 밖에서 최대 c_max초 돈다.
##     (engage_on이면 C 대신 CommanderEngage 붙기 차례, 12-21)
## 대장(우두머리)도 중장과 같은 수 (사용자 12-20). 작은 공격(CommanderKit.SMALL)이 없는 대장은 바꿀 것이 없어 대기만 줄인다.

const D_KEY := &"moves_d"
const A_KEY := &"moves_a"
const B_KEY := &"moves_b"
const D_ARMED := &"moves_d_armed"  # 다가가기 끝 시각
const A_NEXT := &"moves_a_next"
const STEP := &"moves_step"  # [끝 시각, 속도]
const C_SERIAL := &"moves_c_serial"
const C_UNTIL := &"moves_c_until"
const C_SIDE := &"moves_c_side"
## 영웅 쪽 계기 시각 (CommanderMoves.cue_at).
const HERO_CHARGE := &"moves_hero_charge"
const HERO_EMPTY := &"moves_hero_dash_empty"
const HERO_FIN := &"moves_hero_finisher"

## 행동 수 (시험·시뮬 기록): "d" "d_small" "d_approach" "a" "b" "b_small" "c".
static var counts := {}


static func reset() -> void:
	counts.clear()


static func _count(k: String) -> void:
	counts[k] = int(counts.get(k, 0)) + 1


static func drop_all(e: Enemy) -> void:
	CommanderEngage.drop(e)
	for k in [D_ARMED, STEP, C_UNTIL]:
		if e.has_meta(k):
			e.remove_meta(k)


static func tick(e: Enemy, p: Player, r: CommanderMovesRow, d: CommanderMovesData, chase: Vector2) -> Vector2:
	var now := FightSense.now()
	if e.has_meta(STEP):
		var s: Array = e.get_meta(STEP)
		if now < float(s[0]) and now >= float(s[0]) - d.step_time - 0.01:
			return s[1]
		e.remove_meta(STEP)
	var out := _d(e, p, r, d, chase, now)
	_b(e, p, r)
	var step := _a(e, p, r, d, now)
	if step != Vector2.INF:
		return step
	if out == chase:
		out = CommanderEngage.steer(e, p, d, chase, now) if d.engage_on else _c(e, p, r, d, chase, now)  # 12-21 붙기 차례가 C를 갈음
	return out


## --- D 기 모으기 끊기 ---
static func _d(e: Enemy, p: Player, r: CommanderMovesRow, d: CommanderMovesData, chase: Vector2, now: float) -> Vector2:
	var at := CommanderMoves.cue_at(p, HERO_CHARGE, FightSense.charging(p))
	if r.d_on and at >= 0.0 and CommanderMoves.stage(e, D_KEY, at, r.d_miss, 1) == CommanderMoves.Stage.GO:
		e.set_meta(D_ARMED, now + d.approach_max)
	if not e.has_meta(D_ARMED):
		return chase
	if at < 0.0 or now > float(e.get_meta(D_ARMED)):
		e.remove_meta(D_ARMED)  # 모으기를 풀었거나 너무 오래 — 그만
		return chase
	var to := p.global_position - e.global_position
	var in_range := to.length() <= e.attack.data.trigger_range * d.range_mult
	if in_range or not r.d_approach:
		e.remove_meta(D_ARMED)
		if CommanderMoves.take_punish():
			_count("d")
			if punish(e, r.d_wait, r.d_small):
				_count("d_small")
		return chase
	_count("d_approach")
	return to.normalized() * maxf(chase.length(), own_speed(e))


## --- B 마지막 내닫기 칸 벌주기 ---
static func _b(e: Enemy, p: Player, r: CommanderMovesRow) -> void:
	var at := CommanderMoves.cue_at(p, HERO_EMPTY, p.dash != null and p.dash.charges <= 0)
	if not r.b_on or at < 0.0:
		return
	if CommanderMoves.stage(e, B_KEY, at, r.b_miss, 2) == CommanderMoves.Stage.GO and CommanderMoves.take_punish():
		_count("b")
		if punish(e, r.b_wait, r.b_small):
			_count("b_small")


## 벌주기: 쉬는 중·이어치기 아님일 때 대기를 wait로, small이면 작은 공격으로 (같은 공격 연속 금지 문 AttackSwap). 바꿨으면 true.
static func punish(e: Enemy, wait: float, small: bool) -> bool:
	var a := e.attack
	if a.state != EnemyAttack.State.READY or a.is_chaining():
		return false
	a.hurry(wait)
	if not small:
		return false
	var s := small_of(a)
	return s != null and AttackSwap.to(a, s)


## 작은 공격 (CommanderKit.SMALL 표시, 지금 공격 말고). 없으면 null.
static func small_of(a: EnemyAttack) -> EnemyAttackData:
	var list: Array = a.patterns if not a.patterns.is_empty() else [a.data]
	for x in list:
		if x is EnemyAttackData and x != a.data and (x as EnemyAttackData).has_meta(CommanderKit.SMALL):
			return x
	return null


## --- A 끝 무렵 피하기 --- (걸음 속도, 안 피하면 INF)
static func _a(e: Enemy, p: Player, r: CommanderMovesRow, d: CommanderMovesData, now: float) -> Vector2:
	var fin := CommanderMoves.cue_at(p, HERO_FIN, finisher_shown(p))
	if not r.a_on or e.data.stance or CommanderBasic.no_dodge(e) or now < float(e.get_meta(A_NEXT, -INF)) or own_speed(e) <= 1.0:  # 못 걷는 적장(고정 거대형 구루시마 등)은 비키지 않는다
		return Vector2.INF
	var area := HeroThreat.area(p)
	var at := -1.0
	var center := p.global_position
	var reach := d.finisher_radius
	if not area.is_empty() and now <= float(area[3]):
		at = area[0]
		center = area[1]
		reach = area[2]
	elif fin >= 0.0:
		at = fin
	if at < 0.0 or CommanderMoves.stage(e, A_KEY, at, r.a_miss, 3) != CommanderMoves.Stage.GO:
		return Vector2.INF
	var dir := CommanderSidestep.step_dir(e.global_position, center, reach + d.step_margin, p.global_position)
	if dir == Vector2.ZERO:
		return Vector2.INF
	dir = side_step(dir, d.step_side_deg, e._seed_id() + int(at * 10.0))
	var v := dir * (r.a_px / maxf(d.step_time, 0.05))
	e.set_meta(STEP, [now + d.step_time, v])
	e.set_meta(A_NEXT, now + r.a_cooldown)
	_count("a")
	return v


## 순수: 바깥 방향을 옆으로 deg도 돌림 (어느 쪽인지는 n 홀짝 — 정해진 값). 바깥 몫 cos(deg)는 남는다.
static func side_step(out: Vector2, deg: float, n: int) -> Vector2:
	return out.rotated(deg_to_rad(deg) * (1.0 if n % 2 == 0 else -1.0))


static func finisher_shown(p: Player) -> bool:
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	return c != null and c.finisher_cue.shown


## --- C 사거리 끝 지키기 ---
static func _c(e: Enemy, p: Player, r: CommanderMovesRow, d: CommanderMovesData, chase: Vector2, now: float) -> Vector2:
	if r.c_share <= 0.0:
		return chase
	var a := e.attack
	var left := a.cooldown_left()
	if a.state == EnemyAttack.State.READY and left >= d.c_min_cooldown and int(e.get_meta(C_SERIAL, -1)) != a.windup_serial:
		e.set_meta(C_SERIAL, a.windup_serial)  # 쿨 한 번에 한 번 정한다
		var on := FightSense.roll(e._seed_id(), a.windup_serial * 8 + 4) < r.c_share
		e.set_meta(C_UNTIL, now + minf(d.c_max, left - d.c_return) if on else -INF)
		if on:
			_count("c")
	if now >= float(e.get_meta(C_UNTIL, -INF)) or left <= d.c_return or p.is_dashing():
		return chase
	var reach := hero_reach(p)
	if reach <= 0.0:
		return chase
	if not e.has_meta(C_SIDE):
		e.set_meta(C_SIDE, 1.0 if e._seed_id() % 2 == 0 else -1.0)
	return hold_dir(e.global_position, p.global_position, reach + d.c_margin, float(e.get_meta(C_SIDE))) * maxf(chase.length(), own_speed(e))


## 순수: 영웅에서 hold 거리 안이면 바깥으로, 밖이면 둘레를 천천히 (side 쪽, 0.4배).
static func hold_dir(me: Vector2, hero: Vector2, hold: float, side: float) -> Vector2:
	var off := me - hero
	if off.length_squared() < 1.0:
		off = Vector2.RIGHT
	var out := off.normalized()
	if off.length() < hold:
		return out
	return out.orthogonal() * side * 0.4


## 이 적의 지금 걷는 빠르기 (12-21 '적장들 속도 안 먹히는데?'): 자료 값(data.move_speed)이 아니라 몸에 걸린 값 —
## 등장 배율·덧붙임(speed_mult·affix)·광폭·우두머리 쫓기 빠르기(chase_speed, 대장 빠르기 포함)·깃발 북 빠르게·느려짐.
static func own_speed(e: Enemy) -> float:
	return e.move_speed * e.speed_scale()


## 영웅 평타 칼 거리 (칼을 안 쓰는 원거리 영웅이면 -1: 지킬 끝이 없음).
static func hero_reach(p: Player) -> float:
	var atk := p.get_node_or_null("AutoAttack") as AutoAttack
	var s: BasicAttackData = atk.stats() if atk else (p.hero.attack if p.hero else null)
	if s == null or not s.use_melee:
		return -1.0
	return s.melee_range
