class_name SimTarget
extends RefCounted
## 시뮬 봇이 쫓고 칠 상대 하나 (메인 2026-12-03, build/plan/sim_parity_12-03.md 3절): 물결·우두머리·셋 싸움이 같은 규칙.
## 진짜 게임 자동 조작(tools/sim/game_autopilot.gd)도 같은 봇 코드를 쓴다.
##  ① 닿는 거리(tap_range) 안 — 지금 상대가 아직 닿으면 그대로, 아니면 우선 상대(우두머리), 아니면 가장 가까운 것
##  ② 없으면, 겨누는 중(예고)인 원거리 적이 RANGED_PULL 안이면 그쪽 (사람은 쏘는 놈부터 붙는다)
##  ③ 아니면 우선 상대(우두머리), 없으면 가장 가까운 것 — 지금 상대보다 SWITCH배 넘게 가까울 때만 바꿈 (흔들림 막기)
## 예전: 물결 판은 가장 가까운 적만, 우두머리 판은 우두머리만 (닿는 부하도 안 침), 셋 싸움은 차례대로 → 가까운 우두머리 (trio-aim).
## HH_TARGET=0이면 예전 봇 (견주기).

const RANGED_PULL := 320.0
const SWITCH := 0.75
static var ON: bool = OS.get_environment("HH_TARGET") != "0"


## list: 고를 수 있는 살아 있는 적. cur: 지금 상대 (null 가능). prefer: 우선 상대 (우두머리 판의 우두머리, 없으면 null).
## cur·prefer는 Variant: 지난 틱에 쓰러져 풀린 적이 그대로 들어와도 (형 있는 인자는 풀린 것을 거절해 시뮬이 멈춘다, 검토) 버린다.
static func pick(sim: BossSim, list: Array, cur: Variant, prefer: Variant = null) -> Enemy:
	var p := sim.player.global_position
	var reach := sim.tap_range
	var alive := func(e: Variant) -> bool: return e != null and is_instance_valid(e) and not (e as Enemy).health.is_dead()
	if not alive.call(cur):
		cur = null
	if not alive.call(prefer):
		prefer = null
	# ① 닿는 거리 안
	if cur and _fights(cur) and p.distance_to(cur.global_position) <= reach:
		return cur
	if prefer and p.distance_to(prefer.global_position) <= reach:
		return prefer
	var near := _nearest(list, p, func(e: Enemy) -> bool: return _fights(e) and p.distance_to(e.global_position) <= reach)
	if near:
		return near
	# ② 겨누는 원거리 적
	var shooter := _nearest(list, p, func(e: Enemy) -> bool:
		return e.attack != null and e.attack.state == EnemyAttack.State.WINDUP and e.attack.is_shoot() \
			and p.distance_to(e.global_position) <= RANGED_PULL)
	if shooter:
		return shooter
	# ③ 우선 상대, 없으면 가장 가까운 것 (흔들림 막기)
	if prefer:
		return prefer
	var best := _nearest(list, p, _fights)
	if best == null:
		best = _nearest(list, p, func(_e: Enemy) -> bool: return true)  # 서 있는 것만 남으면 그것이라도
	if cur and best and p.distance_to(best.global_position) >= p.distance_to(cur.global_position) * SWITCH:
		return cur
	return best


## 고를 만한 적: 서 있는 것(깃발·목책·대나무 방패 — move_speed 0)은 다른 적이 있으면 뒤로 (검토: 우두머리 판에서 깃발에 붙어 있던 것).
static func _fights(e: Enemy) -> bool:
	return e.data == null or e.data.move_speed > 0.0


static func _nearest(list: Array, p: Vector2, ok: Callable) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in list:
		if e == null or not is_instance_valid(e) or (e as Enemy).health.is_dead() or not ok.call(e):
			continue
		var d := p.distance_squared_to((e as Enemy).global_position)
		if d < bd:
			bd = d
			best = e
	return best
