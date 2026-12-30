class_name LateStop
extends RefCounted
## 지옥 대장의 '반 박자 늦춤'을 보이게 (33, 메인 12-28): 치기 stop_left초 전에 바닥 예고가 차다 멎고 몸도 치켜든 채 멎었다가, late_hold초 뒤 마저 차며 친다.
## 멎는 것은 그림의 시계뿐이고 실제로 치는 때(EnemyAttack.strike_left)는 그대로다. 멎음을 보려면 바닥이 있어야 하니, 바닥 예고가 없는 지옥에서도
## 늦추는 이 한 번은 바닥을 처음부터 그린다 (TellShowData.RINGED). 지옥의 늦춤 성질(FEINT_LATE) 대장과, 늦게 치는 정예·중장 모두
## (LATE_STRIKE·CommanderBeat, 37 사용자 "중장이 예고가 없이 찌르는데?"). 보통·어려움은 예전 그대로.

const STOP := &"late_stop"  ## 공격에: 멎는 때 (치기 전 초)
const STOP_LEFT := 0.25  ## 정예·중장: 치기 이만큼(초) 전에 멎는다 (대장은 EnemyTraitData.feint_stop_left)
const LAST := &"hell_late_last"  ## 적에: 바로 앞 첫 타를 늦췄나


## 예고가 열리고 늦춤이 다 정해진 뒤 (EnemyActions, 맨 끝): 바로 앞 첫 타를 늦췄으면 이번은 제때, 늦추면 멎음 표시.
## 정예·중장은 늦추는 차례를 그대로 두고 표시만 한다.
static func settle(e: Enemy) -> void:
	var a := e.attack
	if a == null:
		return
	a.remove_meta(STOP)
	if a.data == null or not DifficultyGate.hell(e.difficulty_mode) or a._chain_hit or a.is_shoot():
		return
	var t := trait_of(e)
	if t == null and (e.data == null or e.data.is_boss):
		return
	var stop := t.feint_stop_left if t else STOP_LEFT
	if t and a.late_hold > 0.0 and (bool(e.get_meta(LAST, false)) or special(e)):  # 대장만: 정예·중장은 치는 때를 안 바꾼다 (보이기만, 메인 12-30)
		a.late_hold = 0.0
	e.set_meta(LAST, a.late_hold > 0.0)
	if a.late_hold > 0.0:
		a.set_meta(STOP, maxf(stop, a.data.leap_lock) if a.data.leap else stop)  # 뛰는 기술은 꼭대기에서 멎었다 떨어진다
		a.set_meta(TellShowData.RINGED, a.data)
		e.set_meta(&"hell_turn_armed", false)  # 한 공격에 속임수는 하나 (갈다합 돌진)


static func trait_of(e: Enemy) -> EnemyTraitData:
	if e.data:
		for t in e.data.active_traits(e.difficulty_level, e.wave_number, e.difficulty_mode):
			if t.kind == EnemyTraitData.Kind.FEINT_LATE:
				return t
	return null


## 늦추지도 꺾지도 않는 공격: 광폭 새 기술, 필살(기 모으기부터 사슬 끝까지).
static func special(e: Enemy) -> bool:
	var b := BossBigBeat.of(e)
	return BossFrenzySkill.is_move(e.attack.data) or BossBigBeat.running(e) or (b != null and b.in_chain(e.attack.data))


static func on(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.WINDUP and a.has_meta(STOP) and a.late_hold > 0.0


## 몸이 휘두르는 데 쓰는 초 (3D 동작, LiveAttackMotion): 휘두르다 멎지 않고 꼭대기에서 멎게 멎는 때를 앞당긴다. 바닥·추도 같은 때를 쓰니 함께 멎는다.
## 멎기 전에만 (첫 칸에 정해진다).
static func swing(a: EnemyAttack, secs: float) -> void:
	if secs > float(a.get_meta(STOP)) and a.strike_left() > secs + a.late_hold:
		a.set_meta(STOP, secs)


## 그림이 쓰는 예고 진행 (0~1).
static func ratio(a: EnemyAttack) -> float:
	return clampf(1.0 - left(a) / maxf(a._windup_total, 0.001), 0.0, 1.0)


## 그림이 쓰는 남은 초: 늦추는 예고가 아니면 예고의 남은 초 그대로.
static func left(a: EnemyAttack) -> float:
	return shown_left(a.strike_left(), a.late_hold, float(a.get_meta(STOP))) if on(a) else a.windup_left()


## 지금 멎어 있나 (되풀이 동작을 세운다, EnemySprite3D).
static func stopped(a: EnemyAttack) -> bool:
	if not on(a):
		return false
	var s := float(a.get_meta(STOP))
	return a.strike_left() > s and a.strike_left() <= s + a.late_hold


## 순수: 진짜 남은 초 → 그림에 남은 초 (stop초에서 hold초 동안 멎음).
static func shown_left(left: float, hold: float, stop: float) -> float:
	return left if left <= stop else maxf(left - hold, stop)
