class_name BotRingLeave
extends RefCounted
## 손 봇 7판 (12-23 사용자 "봇은 그거 잘 피하게"): 광폭 외침 고리를 사람처럼 비킨다 — human · reader · dashsave · good. dashfirst는 그대로 (낭비하는 손).
## 외침은 7초쯤 이어지고 대장은 그동안 무적이라 안에 남을 까닭이 없다. 보이는 것만 쓴다: 외침(큰 '광폭 · 무적' 글·기운)이 시작됐다는 것, 고리 그림의 반지름.
##  1) 외침이 시작되면 손의 알아채는 시간(react) 뒤에 고리 밖으로 나간다. 걸어서 WALK_OK초 안에 못 나갈 거리면 내닫고 (있으면, 모자라면 한 번 더), 나머지는 걷는다.
##  2) 밖에서 기다린다: 대장이 걸어오니 (외침 중 170px/초쯤) 가장자리에 붙지 않고 NEAR~FAR px 떨어져 따라 물러난다. 벽이면 옆으로 돈다.
##  3) 기다리는 동안 고리 밖의 졸개는 평소대로 친다 (pick_add). 대장에 붙기·내닫아 치기는 쉰다 (BotFloorSee.keep_out).
##  4) 외침이 끝나고 고리 그림이 사라지면 돌아간다.
## 고리 반지름: 빌드 23은 보통 대장 135~183, 초대형 653~733 (화면 반 너비 330쯤을 넘어 띠가 화면 밖). 빌드 24는 보통 300, 초대형 420으로 맞춘다.
## 예전 길 (HH_BOT_RING=old 또는 다른 손): StageSim의 flee_dir — 알아채는 시간 없이 가장자리까지만 나갔다가 곧장 되돌아가 고리에 스쳤다 (알려진 부풀림).
const HANDS: Array[String] = ["human", "newcomer", "reader", "dashsave", "good"]
const DT := 1.0 / 60.0
const NEAR := 60.0  ## 고리 가장자리(+몸)에서 이만큼 안으로 좁혀지면 다시 물러난다 [짐작: 대장 걸음 0.35초 몫]
const FAR := 110.0  ## 물러날 때는 이만큼 떨어질 때까지 [짐작]
const WALK_OK := 0.3  ## 걸어서 나가는 데 이보다 오래 걸릴 거리면 내닫는다 (초) [짐작: 첫 피해까지 0.6초 − 알아채는 시간]
const BOSS_WALK := 170.0  ## 외침 동안 대장이 따라오는 걸음 (px/초, 보이는 것) — 걸어서 벌어지는 빠르기는 영웅 걸음 − 이것
const STEP := 70.0  ## 갈 쪽으로 이만큼 앞이 걸을 수 있는 땅인지 본다
const TURNS: Array[float] = [30.0, 60.0, 90.0, 120.0, 150.0]

static var OLD: bool = OS.get_environment("HH_BOT_RING") == "old"
static var out := false  ## 이 틱: 알아챘고 고리 밖에서 기다리는 중 (졸개는 침, 대장에는 안 붙음)
static var safe := 0.0  ## 본 고리 반지름 + 영웅 몸 (이 밖이면 안 닿는다)
static var c := {}
static var mid := Vector2.INF  ## 아는 고리의 가운데. 봇 23 (HH_BOT_TRACK): 대장도 고리의 선도 화면 밖이면 마지막에 본 자리, 외침 뒤 한 번도 못 봤으면 INF (모름)
static var _on := false
static var _see := INF
static var _t0 := 0.0
static var _r := 0.0
static var _going := false
static var _side := 0.0
static var _ever_out := false
static var _last_out := false


static func on() -> bool:
	return not OLD and (HANDS.has(BotHands.NAME) or BotPersona.index_of(BotHands.NAME) >= 0)


static func reset() -> void:
	c = {"n": 0, "roar_s": 0.0, "in_s": 0.0, "out_t": 0.0, "out_n": 0, "dash": 0, "reenter": 0, "stuck": 0.0, "add_s": 0.0}
	out = false
	safe = 0.0
	mid = Vector2.INF
	_on = false
	_going = false
	_side = 0.0


## 대장의 고리 그림에서 본 바깥 반지름 (없으면 0). 빌드마다 반지름 식이 달라도 그려진 고리를 읽으니 같다.
static func ring_r(boss: Enemy) -> float:
	if boss == null or not is_instance_valid(boss) or not boss.has_meta(FrenzyRing.META):
		return 0.0
	var m: Variant = boss.get_meta(FrenzyRing.META)
	var ring: FrenzyRing = m as FrenzyRing if is_instance_valid(m) else null
	var r := 0.0
	if ring != null and ring.data.enabled:
		for q in ring.pulses:
			r = maxf(r, float(q["r"]) * ring.data.band_out)
	return r


## 순수: 물러나는 중인가 — NEAR 안으로 좁혀지면 시작, FAR까지 벌어지면 끝 (그 사이는 하던 대로).
static func going(d: float, safe_r: float, was: bool) -> bool:
	if d < safe_r + NEAR:
		return true
	return was and d < safe_r + FAR


## 순수: 내닫아 나갈 거리인가 (고리 안이고, 따라오는 대장에게서 걸어서 벌리기에는 WALK_OK초 넘게).
static func want_dash(d: float, safe_r: float, walk_speed: float) -> bool:
	return d < safe_r and (safe_r - d) / maxf(walk_speed - BOSS_WALK, 1.0) > WALK_OK


## 순수: 갈 쪽 [방향, 고른 옆] — 대장 반대쪽이 막혔으면 옆으로 (한 번 고른 쪽 유지, 그쪽이 다 막히면 반대쪽). 갈 곳 없으면 ZERO.
static func pick_dir(away: Vector2, ok: Callable, side: float) -> Array:
	if ok.call(away):
		return [away, 0.0]
	var sides := [side] if side != 0.0 else [1.0, -1.0]
	for deg in TURNS:
		for s: float in sides:
			var v := away.rotated(deg_to_rad(deg) * s)
			if ok.call(v):
				return [v, s]
	return pick_dir(away, ok, 0.0) if side != 0.0 else [Vector2.ZERO, 0.0]


## 순수: 칠 졸개 자리 고르기 — 고리 밖(여유 NEAR)에 있는 것 가운데 영웅에게 가장 가까운 것의 차례 (없으면 -1).
static func pick_spot(spots: PackedVector2Array, boss_at: Vector2, at: Vector2, safe_r: float) -> int:
	var best := -1
	for i in spots.size():
		if spots[i].distance_to(boss_at) < safe_r + NEAR:
			continue
		if best < 0 or at.distance_squared_to(spots[i]) < at.distance_squared_to(spots[best]):
			best = i
	return best


## 고리의 가운데로 아는 자리.
static func middle(boss: Enemy) -> Vector2:
	return mid if _on and mid != Vector2.INF else boss.global_position


## 기다리는 동안 칠 졸개 (없으면 null).
static func pick_add(list: Array, boss: Enemy, at: Vector2) -> Enemy:
	var adds: Array[Enemy] = []
	var spots := PackedVector2Array()
	for e: Enemy in list:
		if e != boss and is_instance_valid(e) and e.health and not e.health.is_dead():
			adds.append(e)
			spots.append(e.global_position)
	var i := pick_spot(spots, middle(boss), at, safe)
	if i >= 0:
		c["add_s"] += DT
	return adds[i] if i >= 0 else null


## 매 틱 (BotFloorSee.tick): 고리에서 물러나느라 걸었으면 true (그 틱은 치지 않는다 — 한 엄지).
static func tick(bot: StageSim, boss: Enemy, now: float) -> bool:
	out = false
	if c.is_empty():
		reset()
	var r_now := ring_r(boss)
	if not (BossFrenzyRoar.roaring(boss) or r_now > 0.0):
		_on = false
		_going = false
		return false
	var p := bot.player
	if not _on:
		_on = true
		c["n"] += 1
		var re: Array = BotHands.P["react"]
		_see = now + BotRng.range_f(&"roar_react", [int(c["n"])], float(re[0]), float(re[1]))
		_t0 = now
		_r = 0.0
		_ever_out = false
		_last_out = false
		mid = Vector2.INF
	if not BotSight.TRACK or BotHands.b("offscreen") or SimHuman.visible(bot, boss) or BotSight.ring_seen(bot, boss):
		mid = boss.global_position
	_r = maxf(_r, r_now)
	if _r <= 0.0 or mid == Vector2.INF:
		return false
	safe = _r + p.body_radius
	var to := p.global_position - mid
	var d := to.length()
	var is_out := d >= safe
	c["roar_s"] += DT
	c["in_s"] += 0.0 if is_out else DT
	if is_out and not _ever_out:
		_ever_out = true
		c["out_t"] += now - _t0
		c["out_n"] += 1
	if _last_out and not is_out:
		c["reenter"] += 1
	_last_out = is_out
	if now < _see:
		return false
	_going = going(d, safe, _going)
	if not _going:
		out = true
		return false
	var at := p.global_position
	var pd := pick_dir(to / d if d > 1.0 else Vector2.DOWN, func(v: Vector2) -> bool: return SimFloor.walkable(p, at + v * STEP), _side)
	_side = pd[1]
	var dir: Vector2 = pd[0]
	if dir == Vector2.ZERO:
		c["stuck"] += DT
		out = true
		return false
	if not p.is_dashing() and want_dash(d, safe, p.move_speed * p.press_walk_mult) and p.dash.can_consume() and BotLift.dash(p, dir):
		c["dash"] += 1
	p.set_move_input(dir)
	return true
