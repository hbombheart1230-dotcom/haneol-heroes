class_name HitCounter
extends RefCounted
## 받아치기 자세 (EnemyAttackData.on_hit_counter, 12-13 공용 — 죽림공 '그때 치면 손해'): 자세 예고 중 영웅에게 맞으면
## 자세를 거두고 정해진 반격으로 곧장 넘어간다. 반격은 자기 예고(데이터 windup, 짧게 읽히는 값)로 새로 시작한다.
## 안 맞으면 아무 일 없음 (자세는 그대로 친다). 기본 끔(null) — 다른 적은 그대로. 한 자세에 한 번: 반격 예고는 맞아도 다시 넘어가지 않는다
## (반격 데이터에 자세가 또 있어도 — 그 예고에 MARK). 새로 시작한 자세 예고는 다시 한 번.
## 막는 경우: 무력화(그로기·쓰러짐)·기절 중, 큰 박자 잠금. 같은 공격 연속 문은 지난다 (자세에 매인 수, AttackSwap.counter).
## 못 넘어가면 (반격 예고 시작이 거절: 뛰기 동시 상한·사격 자리 문 등) 자세 예고를 그대로 둔다 (남은 시간·예고 슬롯·한 박자 그대로).
## 반격 예고 시작 뒤처리는 보통 예고와 같은 EnemyActions.on_windup (소리·표시·틀 읽기).

## 반격 예고 표시: 그 예고의 windup_serial (예고마다 새 번호라 다음 자세 예고에선 저절로 풀린다).
const MARK := &"hit_counter_serial"


## 살아 있는 채 맞았을 때 (EnemyDamage.on_damaged, 맞은 피해 > 0·약한 타 아님). 반격으로 넘어갔으면 true.
static func on_hit(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
		return false
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or a.data == null or a.data.on_hit_counter == null:
		return false
	if int(a.get_meta(MARK, -1)) == a.windup_serial:  # 이 예고가 이미 반격 예고
		return false
	if BossBreak.broken(e) or e.is_stunned() or a.has_meta(BossBigBeat.LOCK):
		return false
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return false
	var stance := a.data
	# 자세 거둠 (begin은 READY에서만 시작): cancel이 바꾸는 것(state·_holding·예고 슬롯)만 적어 두고, 못 넘어가면 그대로 되돌린다.
	# begin은 거절할 때 아무것도 바꾸지 않으므로 (EnemyAttackPhase.begin 앞머리) 나머지(남은 시간·쿨다운·이어치기 등)는 그대로다.
	var holding := a._holding
	var slots := EnemyAttack.active_windups
	a.cancel()
	if not AttackSwap.counter(a, BossFrenzySwap.live(e, stance.on_hit_counter)) or not a.begin_windup(e.global_position, p):
		AttackSwap.counter(a, stance)  # 자세에 매인 되돌리기 (같은 종류 문 밖 — 예고 중인 자세를 다른 공격으로 바꾸지 않게)
		a.state = EnemyAttack.State.WINDUP
		a._holding = holding
		EnemyAttack.active_windups = slots
		return false
	a.set_meta(MARK, a.windup_serial)
	EnemyActions.on_windup(e)
	return true
