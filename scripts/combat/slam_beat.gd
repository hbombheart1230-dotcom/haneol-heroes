class_name SlamBeat
extends RefCounted
## 적장의 큰 한 방(내려찍기·뛰어내리기·돌진·필살) 박자 (35, 메인 12-28): 치켜든 꼭대기에서 한 번 숨을 멈췄다가 휘두르고, 땅이 답한다.
## 숨은 예고 안에서 몸 동작의 시계만 나눈다 (지옥 늦춤 LateStop과 같은 길) — 예고 길이·바닥 예고·치는 때는 그대로.
## 땅의 답은 제 맞는 순간(BossHitFx 등)이 없는 큰 한 방에만, 이미 있는 바닥 튐(GroundHitFx)으로 등급만큼.

const BREATH := 0.12  ## 멈추는 초
const ROOM := 0.2  ## 숨·휘두름 말고 이만큼(초)은 치켜드는 시간이 남아야 멈춘다
const SHAKE := [0.0, 0.16, 0.3]  ## 정예·중장·대장 흔들림
const REACH := [0.6, 0.8, 1.0]
const MIN_R := 70.0


static func big(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null:
		return false
	if EnemyAttackFx.is_pilsal(e, d):
		return true
	if d.damage <= 0:
		return false
	return d.kind == EnemyAttackData.Kind.CHARGE or d.leap or (d.kind == EnemyAttackData.Kind.SLAM and d.radius >= MIN_R)


## 정예 0 · 중장 1 · 대장 2 (졸병 -1).
static func rank(e: Enemy) -> int:
	if e.data == null or e.data.attack_fx == null:
		return -1
	return maxi(TierLookData.tier(e.data) - 1, 0)


static func breathes(e: Enemy) -> bool:
	var a := e.attack
	return a != null and a.state == EnemyAttack.State.WINDUP and not LateStop.on(a) and rank(e) >= 0 and big(e, a.data)


## 몸이 보는 예고 진행 (0~1): 꼭대기(휘두름 swing초 앞)에서 BREATH초 멎고, 휘두름은 제 빠르기 그대로.
static func ratio(a: EnemyAttack, swing: float) -> float:
	var total := LiveAttackMotion.strike_total(a)
	return clampf(1.0 - shown_left(a.strike_left(), total, swing) / maxf(total, 0.001), 0.0, 1.0)


## 순수: 진짜 남은 초 → 몸이 보는 남은 초. 치켜들기가 그만큼 조금 빨라지고, 그 몫을 꼭대기에서 쉰다.
static func shown_left(left: float, total: float, stop: float) -> float:
	if left <= stop or total < stop + BREATH + ROOM:
		return left
	return maxf(stop + (left - stop - BREATH) * (total - stop) / (total - stop - BREATH), stop)


## 되풀이 동작(달려드는 다리)이 멎는 때: 튀어나가기 바로 앞.
static func still(e: Enemy) -> bool:
	return e.attack != null and e.attack.strike_left() <= BREATH and breathes(e)


## 치는 순간 (EnemyAttackFx.strike): 땅의 답. 돌진은 몸이 멈춘 자리에서. 이어치는 묶음·필살은 마지막 타만 (화면이 시끄럽지 않게).
static func answer(e: Enemy, d: EnemyAttackData) -> void:
	var r := rank(e)
	if r < 0 or not big(e, d) or not (StrikeLead.fits(e, d) or _bare_charge(e, d)) or d.follow_up != null:
		return
	if d.kind == EnemyAttackData.Kind.CHARGE:
		if r > 0:
			var who: WeakRef = weakref(e)
			e.create_tween().tween_callback(func() -> void: _ground((who.get_ref() as Enemy), d.width * 0.8, r)).set_delay(d.charge_time)
		return
	var at := e.global_position
	if d.kind == EnemyAttackData.Kind.SLAM and not d.leap:
		at = e.attack.target_point
	elif d.kind == EnemyAttackData.Kind.CONE or d.kind == EnemyAttackData.Kind.THRUST:
		at += e.attack.aim_dir * maxf(d.radius, d.length) * 0.6
	_ground(e, maxf(d.radius, MIN_R), r, at)


## 제 맞는 순간(튀는 땅·붓 획·갈라진 길)이 없는 돌진인가.
static func _bare_charge(e: Enemy, d: EnemyAttackData) -> bool:
	var fx := e.data.attack_fx
	var own := EliteBrush.of(e)
	return d.kind == EnemyAttackData.Kind.CHARGE and (own == null or own.charge == null) and RoadFx.of(fx, d) == null and not (BossHitFx.pick(e, d, fx) is BossHitData)


## 맞닿음 그림을 언제 놓나: 돌진은 몸이 띠 끝에 거의 닿을 때 (예전엔 몸보다 먼저 끝에서 터졌다), 나머지는 바로.
static func at_stop(e: Enemy, d: EnemyAttackData, draw: Callable) -> void:
	if d.kind == EnemyAttackData.Kind.CHARGE and d.charge_time > 0.1 and e.is_inside_tree():
		e.create_tween().tween_callback(draw).set_delay(d.charge_time * 0.6)
	else:
		draw.call()


static func _ground(e: Enemy, reach: float, r: int, at: Vector2 = Vector2.INF) -> void:
	if e == null or not is_instance_valid(e) or e.health.is_dead():
		return
	GroundHitFx.burst(e.global_position if at == Vector2.INF else at, minf(reach, 170.0) * REACH[r], false, r == 2, GroundHitFx.troop_kind())
	if SHAKE[r] > 0.0:
		Feedback.shake_to(SHAKE[r])
