class_name BossFairGate
extends RefCounted
## 보스 틀 우두머리의 공정함 문 (BossFrameData '공정함', 메인 12-13 4기술 — 사람 봇 죽음 진단 waki_a_bot_deaths 4장 3번):
##   1. 밀치기·끌기가 영웅에 걸린 뒤 control_grace초 (+ 끌려가는 시간) 동안 우두머리는 예고가 짧은(control_grace_windup 밑) 공격을
##      시작하지 않는다 — 끌려와 자리 잡기 전에 못 읽는 수가 꽂히지 않게. 이어치기 다음 타는 막지 않는다 (이미 시작한 묶음).
##   2. 큰 수 예고·필살(기 모으기부터 사슬 끝까지) 동안 (crowd_wait_big) 부르기 줄은 서지 않고, 큰 수·필살 예고 동안 다른 적 사격은
##      쏘는 순간에서 기다린다 (기 모으기 셈 동안은 쏜다 — 예고가 아니다).
##      버리지 않는다: 끝나면 바로 (몰려오기·붐비는 싸움 그대로, 겹치기만 피함).
## 틀이 없거나 값이 꺼져 있으면 모두 거짓 — 다른 우두머리는 그대로.

const GRACE := &"boss_fair_grace_until"
## 큰 수·필살로 막기 시작한 때 (crowd_hold_max 상한) — 부르기 줄(필살 내내)과 사격(예고 동안)은 시계를 따로.
const HELD_BEAT := &"boss_fair_held_beat"
const HELD_FIRE := &"boss_fair_held_fire"


## 밀치기·끌기·묶기가 영웅에 걸렸다 (BossPresence.on_control · EnemyActions.control 묶기, 시뮬에서도).
static func on_control(e: Enemy, d: EnemyAttackData) -> void:
	var f := BossFrame.of(e)
	if f == null or f.control_grace <= 0.0 or d == null:
		return
	e.set_meta(GRACE, EnemyAttack.now_sec() + maxf(d.pull_time, d.root_time) + f.control_grace)  # 끌려가는/묶인 시간 + 쉼


## 끌기·밀치기·묶기 뒤 쉼 중인가 (끌려가는·묶인 시간 + control_grace): 다른 적도 이동안 새 공격을 시작하지 않는다 (BossHush, 12-23).
static func resting(e: Enemy) -> bool:
	return e != null and e.has_meta(GRACE) and EnemyAttack.now_sec() < float(e.get_meta(GRACE))


## 우두머리 e가 지금 공격 예고를 미뤄야 하나 (EnemyAttack.big_defer 문, 이어치기 다음 타는 이 문을 지나지 않는다).
static func unread_held(e: Enemy) -> bool:
	if e == null or e.attack == null or e.attack.data == null or not e.has_meta(GRACE):
		return false
	if EnemyAttack.now_sec() >= float(e.get_meta(GRACE)):
		e.remove_meta(GRACE)
		return false
	var f := BossFrame.of(e)
	return f != null and unread(e.attack.data, f.control_grace_windup)


## 순수 로직: 읽기 어려운 수인가 (예고가 min_windup초보다 짧다).
static func unread(d: EnemyAttackData, min_windup: float) -> bool:
	return d != null and d.windup < min_windup


## 생성기 sp에 큰 수를 겨누는 틀 우두머리가 있나. whole_beat: 필살은 기 모으기부터 (부르기 줄), 거짓이면 예고 동안만 (사격).
static func crowd_held(sp: Node, whole_beat: bool = true) -> bool:
	if sp == null or not is_instance_valid(sp):
		return false
	for n in sp.get_children():
		var b := n as Enemy
		if b and b.data and b.data.is_boss and ((whole_beat and BossFrenzySkill.alone(b)) or big_now(b, whole_beat)):
			return true
	return false


## 틀 우두머리 b가 큰 수 예고 중이거나 필살 중인가 (crowd_wait_big이 켜진 틀만). whole_beat면 필살 기 모으기~사슬 끝 내내.
static func big_now(b: Enemy, whole_beat: bool = true) -> bool:
	var f := BossFrame.of(b)
	if f == null or not f.crowd_wait_big or b.health == null or b.health.is_dead():
		return false
	if BossDebuff.quiet(b):  # 디버프가 영웅을 붙든 동안도 (12-23)
		return true
	var bb := BossBigBeat.of(b)
	var a := b.attack
	var winding := a != null and a.state == EnemyAttack.State.WINDUP
	var run := bb != null and bb.state == BossBigBeat.State.RUN
	var on := (run and (whole_beat or (winding and bb.in_chain(a.data)))) or (winding and BigHit.is_big(a.data))
	# 시계는 막는 까닭(이 필살 한 번 / 이 예고 한 번)에 묶는다 — 묻는 빈도와 무관 (부르기 줄은 쉬는 동안 안 묻는다, 독립 검토 12-13)
	var why := ("run:%d" % bb.serial()) if run and whole_beat else ("w:%d" % (a.windup_serial if a else -1))
	return capped(b, HELD_BEAT if whole_beat else HELD_FIRE, on, why, f.crowd_hold_max)


## 상한 (메타 key = [까닭, 시작]): 같은 까닭(why)으로 막은 지 max_s초 안이면 참. 까닭이 바뀌면 새로 센다.
## on이 아니면 시계를 지우고 거짓. max_s ≤ 0 = 상한 없음.
static func capped(b: Enemy, key: StringName, on: bool, why: String, max_s: float) -> bool:
	if not on:
		b.remove_meta(key)
		return false
	var now := EnemyAttack.now_sec()
	var t: Array = b.get_meta(key, [])
	if t.size() != 2 or t[0] != why:
		t = [why, now]
		b.set_meta(key, t)
	return max_s <= 0.0 or now - float(t[1]) < max_s


## 적 e의 사격을 지금 쏘지 말고 기다릴까 (EnemyAttack.fire_hold, 우두머리 아닌 적): 큰 수·필살 예고 동안만.
static func fire_held(e: Enemy) -> bool:
	if e and is_instance_valid(e) and e.attack and e.attack.data and e.attack.data.has_meta(BossEscort.MINE):
		return false  # 호위의 한 발은 예고한 때에 쏜다 (붙잡으면 대장의 다음 타와 같은 순간이 된다)
	return e != null and is_instance_valid(e) and crowd_held(e.get_parent(), false)
