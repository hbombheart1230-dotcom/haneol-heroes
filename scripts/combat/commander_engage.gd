class_name CommanderEngage
extends RefCounted
## 적장 붙기 차례 (사용자 12-21 20.18 폰: "달라붙어 뚜드려 맞으러 들어오지, 칼질이 없으니까").
##   붙는 까닭 = 칠 때: 공격이 곧(engage_lead초 안) 나갈 때만 차례(붙기 표)를 받아 들어오고, 예고를 시작하면 표를 놓는다.
##   평소(쿨 중·표 없음)엔 영웅 칼 거리 + ring_margin 둘레를 돈다 (한두 걸음 밖). 치고 나면 engage_rest초 다시 못 받아 빠진다.
##   여럿이면 표는 하나: 하나만 붙고 나머지는 둘레를 돈다. 대장은 표를 먼저 가져간다 (12-09 '적장은 치명적').
##   대장전 (12-29 재기: 정예가 표를 91번 받고 70번을 못 치고 놓았다 — 영웅에게서 평균 487px, 사거리까지 298px 밖에서 받아 걸어오다 끝남):
##     옆 적장은 대장과 따로 표 하나를 쓰고, 닿을 만한 거리에서만 받아 뛰어 들어온다. 대장이 큰 예고·필살 중이면 받지도 들어오지도 않는다 (side_*).
## 영웅은 묶지 않는다 (pin-lock 없음): 적장 쪽 걸음만 바꾼다. 쏘는 적장·대형·기마·우두머리 내닫기·틀 걸음은 그대로.
## 둘레 안이어도 제 공격 사거리에 닿고 쿨이 끝났으면 그대로 친다 (EnemyAttack.tick이 먼저 돈다 — 공격을 막지 않는다).
## 영웅이 먼저 붙으면 (기술 쉬는 중) 맞고 서 있지 않고 한 걸음 물러난다 (_back). 평타는 표(CommanderBasic)에 줄이 있는 적장만 (12-22, 12-21 '기술만'은 풀림).
## 맞아 멈춤(개별 히트스톱) 동안에도 쉬는 시계는 간다 (tick_frozen): 칼 안 시간의 10~18%가 멈춤이었다 (12-21 탐침).

## 표를 쥔 적 (instance id, 0 = 비었음)·받은 시각·받을 때의 예고 번호.
static var _holder: int = 0
static var _since: float = -INF
static var _serial: int = -1
## 대장전 옆 적장의 표 [적, 받은 시각, 예고 번호].
static var _side := [0, -INF, -1]
## 적별: 다시 표를 받을 수 있는 시각 · 도는 쪽.
const REST := &"engage_rest_until"
const SIDE := &"engage_side"
## 다시 물러설 수 있는 시각.
const BACK_NEXT := &"engage_back_next"

## 시험·시뮬 셈: "grant" 표 받음 · "strike" 표 쥐고 예고 시작 · "timeout" 못 치고 놓음 · "ring" 둘레 돈 틱 · "back" 영웅이 붙어 물러난 걸음.
static var counts := {}


static func reset() -> void:
	_holder = 0
	_since = -INF
	_serial = -1
	_side = [0, -INF, -1]
	counts.clear()
	CommanderFormation.reset()


static func _count(k: String) -> void:
	counts[k] = int(counts.get(k, 0)) + 1


static func holder() -> int:
	return _holder


## 이 적장이 지금 표를 쥐었나 (대장전의 옆 적장 표까지).
static func holds(e: Enemy) -> bool:
	return e.get_instance_id() == _holder or e.get_instance_id() == int(_side[0])


## 이 적의 걸음을 붙기 차례가 맡나: 칼로 치는 적장이고 다른 특별한 걸음 중이 아님.
static func applies(e: Enemy) -> bool:
	var a := e.attack
	if a == null or a.is_shoot() or e.formation != null or e.data == null or e.data.preferred_range > 0.0 or CommanderMovesActs.own_speed(e) <= 1.0:  # 못 걷는 적장 (고정 거대형)
		return false
	if GallopRun.data_of(e) != null or e.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(e) != Vector2.INF:
		return false
	return not (e.brain and e.brain.sweep_left > 0.0)


## 쏘는·돕는 적장이 뒷줄 자리를 지킬 때인가 (특별한 걸음 중이 아님).
static func keeps_row(e: Enemy) -> bool:
	return CommanderFormation.takes_slot(e) and CommanderFormation.keeps_range(e) and not e.has_meta(BossFrameStep.STEP) \
		and BossChaseDash.velocity_of(e) == Vector2.INF and not (e.brain and e.brain.sweep_left > 0.0)


## 표 놓기 (기절·조용함·죽음, CommanderMovesActs.drop_all).
static func drop(e: Enemy) -> void:
	if _holder == e.get_instance_id():
		_holder = 0
	if int(_side[0]) == e.get_instance_id():
		_side[0] = 0


## CommanderMovesActs.tick 끝 (다른 행동이 걸음을 안 바꿨을 때). chase를 바꿔 돌려준다.
static func steer(e: Enemy, p: Player, d: CommanderMovesData, chase: Vector2, now: float) -> Vector2:
	var pair := BossEscortWalk.velocity_of(e)  # 대장과 호위가 나란히 서고 비켜서는 걸음이 대형·붙기 차례보다 먼저 (33)
	if pair != Vector2.INF:
		if _holder == e.get_instance_id() and e.attack.windup_serial != _serial:
			_release(e, now, d, "strike")
		drop(e)
		return pair
	if not d.engage_on or not applies(e):
		drop(e)
		if d.engage_on and keeps_row(e) and CommanderFormation.has_slot(e, p):  # 쏘는·돕는 적장: 뒷줄 제자리
			return CommanderFormation.walk(e, p, maxf(chase.length(), CommanderMovesActs.own_speed(e)))
		return chase
	var a := e.attack
	var lord := lord_of(e, d)
	if lord:
		var go := _side_go(e, p, d, chase, now, lord)
		if go != Vector2.INF:
			return go
	if a.basic and a.basic.stays():  # 대장 평타가 남았거나 광폭: 물러나지도 돌지도 않는다
		drop(e)
		return chase
	var me := e.get_instance_id()
	if _holder == me:
		if a.windup_serial != _serial:
			_release(e, now, d, "strike")  # 쳤다 → 빠진다
		elif now - _since > d.engage_max:
			_release(e, now, d, "timeout")  # 못 닿음 (영웅이 내닫아 멀어짐 등)
		else:
			return BossRanks.go_in(e, p, chase, CommanderMovesActs.own_speed(e))  # 들어간다 (대장전은 제 자리의 각으로)
	var ready := a.state == EnemyAttack.State.READY and a.cooldown_left() <= d.engage_lead and now >= float(e.get_meta(REST, -INF))
	if ready and lord == null and _can_take(e, now, d):
		_holder = me
		_since = now
		_serial = a.windup_serial
		_count("grant")
		return BossRanks.go_in(e, p, chase, CommanderMovesActs.own_speed(e))
	var back := _back(e, p, d, now)
	if back != Vector2.INF:
		return back
	_count("ring")
	if CommanderFormation.has_slot(e, p):  # 적장이 둘 이상: 둘레를 도는 대신 제자리로 (12-25)
		return CommanderFormation.walk(e, p, CommanderMovesActs.own_speed(e))
	if not e.has_meta(SIDE):
		e.set_meta(SIDE, 1.0 if e._seed_id() % 2 == 0 else -1.0)
	var dir := ring_dir(e.global_position, p.global_position, ring_of(p, d), d.ring_band, float(e.get_meta(SIDE)), d.orbit_k)
	return dir * maxf(chase.length(), CommanderMovesActs.own_speed(e))


## 옆 적장 e가 따로 표를 쓰는 대장전이면 그 대장, 아니면 null.
static func lord_of(e: Enemy, d: CommanderMovesData) -> Enemy:
	if FoeHunt.on() or e.data.is_boss or e.difficulty_mode < d.side_from or not e.is_inside_tree():
		return null
	for n in e.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var b := n as Enemy
		if b and b.data and b.data.is_boss and b.health and not b.health.is_dead() and b.get_parent() == e.get_parent():
			return b
	return null


## 대장전의 옆 적장: 표를 쥐었으면 뛰어 들어가는 걸음, 아니면 INF (평소처럼 둘레·제자리).
static func _side_go(e: Enemy, p: Player, d: CommanderMovesData, chase: Vector2, now: float, lord: Enemy) -> Vector2:
	var a := e.attack
	var me := e.get_instance_id()
	if _holder == me:
		_holder = 0  # 대장이 나오기 전에 받은 표
	if int(_side[0]) == me:
		if a.windup_serial != int(_side[2]):
			return _side_end(e, now, d, "strike")
		if now - float(_side[1]) > d.engage_max:
			return _side_end(e, now, d, "timeout")
	var pairs := FoePairs.of(e.get_parent())
	var tell := BossHush.big_tell(lord) or BossFairGate.resting(lord) or BossDebuff.quiet(lord) or (pairs != null and pairs.live())  # 어차피 못 치는 때: 묶기·끌기 뒤 쉼, 다른 둘의 협공
	if int(_side[0]) != me:
		if not near_enough(e, p, d):  # 아직 멀다 (화면 밖에서 막 나옴 등): 표 없이 먼저 뛰어온다 — 대장전 정예가 시간의 1/3을 화면 밖에서 보냈다
			return _run_in(e, p, d, chase)
		if tell or a.state != EnemyAttack.State.READY or a.cooldown_left() > d.engage_lead or now < float(e.get_meta(REST, -INF)) or not _side_free(now, d):
			return Vector2.INF
		_side = [me, now, a.windup_serial]
		_count("grant")
	if tell:
		_side[0] = 0  # 대장의 큰 예고: 쉼 없이 놓고 물러나 기다린다
		return Vector2.INF
	return _run_in(e, p, d, chase)


## 뛰어 들어가는 걸음: 닿는 데까지 side_run배, 닿으면 제 걸음. 제 자리의 각으로 (대장 그림과 겹치지 않게, 36 대형).
static func _run_in(e: Enemy, p: Player, d: CommanderMovesData, chase: Vector2) -> Vector2:
	var a := e.attack
	var to := p.global_position - e.global_position
	if to.length() <= a.data.trigger_range * 0.9:
		return BossRanks.go_in(e, p, chase, CommanderMovesActs.own_speed(e))
	var speed := CommanderMovesActs.own_speed(e) * run_mult(e, d)
	return BossRanks.go_in(e, p, to.normalized() * speed, speed).limit_length(speed)  # 제자리 걸음의 run_mult(1.5)가 또 곱해지지 않게 (2.3배면 몸 간격도 건너뛴다)


## 뛰는 배수: 화면 밖이면 side_run_off (영웅이 더 빨라 못 따라오던 몫), 보이는 데서는 side_run.
static func run_mult(e: Enemy, d: CommanderMovesData) -> float:
	return d.side_run_off if FightSense.on_screen(e.get_parent(), e.global_position, -40.0) == 0 else d.side_run


static func _side_end(e: Enemy, now: float, d: CommanderMovesData, why: String) -> Vector2:
	_side[0] = 0
	e.set_meta(REST, now + d.engage_rest)
	_count(why)
	return Vector2.INF


static func _side_free(now: float, d: CommanderMovesData) -> bool:
	var h := instance_from_id(int(_side[0])) as Enemy if int(_side[0]) != 0 else null
	return h == null or not is_instance_valid(h) or (h.health != null and h.health.is_dead()) or now - float(_side[1]) > d.engage_max + d.stale_extra


## 표를 쥐고 있는 동안 뛰어서 사거리까지 닿을 만한가 (멀리서 받아 걸어오다 놓치지 않게).
static func near_enough(e: Enemy, p: Player, d: CommanderMovesData) -> bool:
	var left := e.global_position.distance_to(p.global_position) - e.attack.data.trigger_range * 0.9
	return left <= CommanderMovesActs.own_speed(e) * d.side_run * d.engage_max * d.side_reach


## 영웅이 먼저 붙으면 물러남: 기술 쉬는 중(표 없음)에 영웅 칼 안이면 바깥·옆으로 한 걸음 (back_px를 step_time에, back_cooldown마다).
## 걸음은 CommanderMovesActs.STEP으로 (A 피하기와 같은 길). 걸음 속도, 안 물러나면 INF.
static func _back(e: Enemy, p: Player, d: CommanderMovesData, now: float) -> Vector2:
	if d.back_px <= 0.0 or now < float(e.get_meta(BACK_NEXT, -INF)):
		return Vector2.INF
	var reach := CommanderMovesActs.hero_reach(p)
	var off := e.global_position - p.global_position
	if off.length() > (reach if reach > 0.0 else d.ring_default):
		return Vector2.INF
	var out := off.normalized() if off.length_squared() > 1.0 else Vector2.RIGHT
	var dir := CommanderMovesActs.side_step(out, d.back_side_deg, e._seed_id() + int(now * 10.0))
	var v := dir * (d.back_px / maxf(d.step_time, 0.05))
	e.set_meta(CommanderMovesActs.STEP, [now + d.step_time, v])
	e.set_meta(BACK_NEXT, now + d.back_cooldown)
	_count("back")
	return v


## 맞아 멈춘 동안 (EnemyHalt.tick_freeze): 붙기 차례 + 적장이면 공격 쉬는 시계만 흐른다 (몸·예고는 멈춘 그대로).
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
