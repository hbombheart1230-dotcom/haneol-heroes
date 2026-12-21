class_name CommanderEngage
extends RefCounted
## 적장 붙기 차례 (사용자 12-21 20.18 폰: "달라붙어 뚜드려 맞으러 들어오지, 칼질이 없으니까"). 스위치 '적장 행동' 새로일 때만.
##   붙는 까닭 = 칠 때: 공격이 곧(engage_lead초 안) 나갈 때만 차례(붙기 표)를 받아 들어오고, 예고를 시작하면 표를 놓는다.
##   평소(쿨 중·표 없음)엔 영웅 칼 거리 + ring_margin 둘레를 돈다 (한두 걸음 밖). 치고 나면 engage_rest초 다시 못 받아 빠진다.
##   여럿이면 표는 하나: 하나만 붙고 나머지는 둘레를 돈다. 대장은 표를 먼저 가져간다 (12-09 '적장은 치명적').
## 영웅은 묶지 않는다 (pin-lock 없음): 적장 쪽 걸음만 바꾼다. 쏘는 적장·대형·기마·우두머리 내닫기·틀 걸음은 그대로.
## 둘레 안이어도 제 공격 사거리에 닿고 쿨이 끝났으면 그대로 친다 (EnemyAttack.tick이 먼저 돈다 — 공격을 막지 않는다).
## 붙으면 친다: 영웅이 따라붙어 칼 안에 들어오면 (쿨 한 번에 한 번) 남은 쉬는 시간을 blade_wait로 줄이고 표를 받는다 — 예고는 그대로 다 보인다.
## 맞아 멈춤(개별 히트스톱) 동안에도 쉬는 시계는 간다 (tick_frozen): 칼 안 시간의 10~18%가 멈춤이었다 (12-21 탐침).

## 표를 쥔 적 (instance id, 0 = 비었음)·받은 시각·받을 때의 예고 번호.
static var _holder: int = 0
static var _since: float = -INF
static var _serial: int = -1
## 적별: 다시 표를 받을 수 있는 시각 · 도는 쪽.
const REST := &"engage_rest_until"
const SIDE := &"engage_side"
## 칼 안 줄이기를 한 쿨 (예고 번호).
const BLADE := &"engage_blade_serial"

## 시험·시뮬 셈: "grant" 표 받음 · "strike" 표 쥐고 예고 시작 · "timeout" 못 치고 놓음 · "ring" 둘레 돈 틱.
static var counts := {}


static func reset() -> void:
	_holder = 0
	_since = -INF
	_serial = -1
	counts.clear()


static func _count(k: String) -> void:
	counts[k] = int(counts.get(k, 0)) + 1


static func holder() -> int:
	return _holder


## 이 적의 걸음을 붙기 차례가 맡나: 칼로 치는 적장이고 다른 특별한 걸음 중이 아님.
static func applies(e: Enemy) -> bool:
	var a := e.attack
	if a == null or a.is_shoot() or e.formation != null or e.data == null or e.data.preferred_range > 0.0:
		return false
	if GallopRun.data_of(e) != null or e.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(e) != Vector2.INF:
		return false
	return not (e.brain and e.brain.sweep_left > 0.0)


## 표 놓기 (기절·조용함·죽음, CommanderMovesActs.drop_all).
static func drop(e: Enemy) -> void:
	if _holder == e.get_instance_id():
		_holder = 0


## CommanderMovesActs.tick 끝 (다른 행동이 걸음을 안 바꿨을 때). chase를 바꿔 돌려준다.
static func steer(e: Enemy, p: Player, d: CommanderMovesData, chase: Vector2, now: float) -> Vector2:
	if not d.engage_on or not applies(e):
		drop(e)
		return chase
	var a := e.attack
	var me := e.get_instance_id()
	if _holder == me:
		if a.windup_serial != _serial:
			_release(e, now, d, "strike")  # 쳤다 → 빠진다
		elif now - _since > d.engage_max:
			_release(e, now, d, "timeout")  # 못 닿음 (영웅이 내닫아 멀어짐 등)
		else:
			return chase  # 들어간다
	_blade(e, p, d, now)
	var ready := a.state == EnemyAttack.State.READY and a.cooldown_left() <= d.engage_lead and now >= float(e.get_meta(REST, -INF))
	if ready and _can_take(e, now, d):
		_holder = me
		_since = now
		_serial = a.windup_serial
		_count("grant")
		return chase
	_count("ring")
	if not e.has_meta(SIDE):
		e.set_meta(SIDE, 1.0 if e._seed_id() % 2 == 0 else -1.0)
	var dir := ring_dir(e.global_position, p.global_position, ring_of(p, d), d.ring_band, float(e.get_meta(SIDE)), d.orbit_k)
	return dir * maxf(chase.length(), e.data.move_speed * e.speed_scale())


## 붙으면 친다: 영웅 칼 안 + 쉬는 중 + 이번 쿨에 아직 안 줄임 + 표를 받을 수 있음 → 쉬는 시간을 blade_wait로 (표는 바로 아래에서 받는다).
static func _blade(e: Enemy, p: Player, d: CommanderMovesData, now: float) -> void:
	var a := e.attack
	if d.blade_wait < 0.0 or a.state != EnemyAttack.State.READY or a._cooldown <= d.blade_wait or a.is_chaining():
		return
	if int(e.get_meta(BLADE, -1)) == a.windup_serial or now < float(e.get_meta(REST, -INF)):
		return
	var reach := CommanderMovesActs.hero_reach(p)
	if e.global_position.distance_to(p.global_position) > (reach if reach > 0.0 else d.ring_default) or not _can_take(e, now, d):
		return
	e.set_meta(BLADE, a.windup_serial)
	a.hurry(d.blade_wait)
	_count("blade")


## 맞아 멈춘 동안 (EnemyHalt.tick_freeze): 스위치 새로 + 붙기 차례 + 적장이면 공격 쉬는 시계만 흐른다 (몸·예고는 멈춘 그대로).
static func tick_frozen(e: Enemy, delta: float) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.READY or a._cooldown <= 0.0 or not CommanderMoves.handles(e):
		return
	var d := CommanderMoves.data()
	if d.engage_on and d.freeze_clock:
		a._cooldown = maxf(a._cooldown - delta, 0.0)


static func _release(e: Enemy, now: float, d: CommanderMovesData, why: String) -> void:
	_holder = 0
	e.set_meta(REST, now + d.engage_rest)
	_count(why)


## 표가 비었나 (쥔 적이 사라졌거나 오래 쥐고 있으면 빈 것으로). 대장은 정예·중장에게서 뺏는다.
static func _can_take(e: Enemy, now: float, d: CommanderMovesData) -> bool:
	if _holder == 0:
		return true
	var h := instance_from_id(_holder) as Enemy
	if h == null or not is_instance_valid(h) or (h.health != null and h.health.is_dead()) or now - _since > d.engage_max + d.stale_extra:
		_holder = 0
		return true
	if e.data.is_boss and not h.data.is_boss:
		return true
	return false


## 둘레 거리: 영웅 칼 거리(칼이 없으면 ring_default) + ring_margin.
static func ring_of(p: Player, d: CommanderMovesData) -> float:
	var reach := CommanderMovesActs.hero_reach(p)
	return (reach if reach > 0.0 else d.ring_default) + d.ring_margin


## 순수: 둘레 ring ± band 밖이면 다가가고, 안쪽이면 바깥으로, 둘레 위면 side 쪽으로 orbit_k 빠르기로 돈다.
static func ring_dir(me: Vector2, hero: Vector2, ring: float, band: float, side: float, orbit_k: float) -> Vector2:
	var off := me - hero
	if off.length_squared() < 1.0:
		off = Vector2.RIGHT
	var dist := off.length()
	var out := off / dist
	if dist > ring + band:
		return -out
	if dist < ring - band:
		return out
	return out.orthogonal() * side * orbit_k
