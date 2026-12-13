class_name HitCounter
extends RefCounted
## 받아치기 자세 (EnemyAttackData.on_hit_counter, 12-13 공용 — 죽림공 '그때 치면 손해'): 자세 예고 중 영웅에게 맞으면
## 자세를 거두고 정해진 반격으로 곧장 넘어간다. 반격은 자기 예고(데이터 windup, 짧게 읽히는 값)로 새로 시작한다.
## 안 맞으면 아무 일 없음 (자세는 그대로 친다). 기본 끔(null) — 다른 적은 그대로. 한 자세에 한 번 (반격에 자세가 또 있으면 그것도 한 번).
## 막는 경우: 무력화(그로기·쓰러짐)·기절 중, 큰 박자 잠금. 같은 공격 연속 문은 지난다 (자세에 매인 수, AttackSwap.counter).
## 반격 예고 시작 뒤처리는 보통 예고와 같은 EnemyActions.on_windup (소리·표시·틀 읽기).


## 살아 있는 채 맞았을 때 (EnemyDamage.on_damaged, 맞은 피해 > 0·약한 타 아님). 반격으로 넘어갔으면 true.
static func on_hit(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
		return false
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or a.data == null or a.data.on_hit_counter == null:
		return false
	if BossBreak.broken(e) or e.is_stunned() or a.has_meta(BossBigBeat.LOCK):
		return false
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return false
	var stance := a.data
	a.cancel()  # 자세 거둠: 예고 슬롯을 돌려주고 READY (고르는 보스도 예고 중 끊김은 다음 공격을 고르지 않는다)
	if not AttackSwap.counter(a, stance.on_hit_counter) or not a.begin_windup(e.global_position, p):
		AttackSwap.restore(a, stance)  # 못 넘어가면 자세 공격을 그대로 다음 차례로
		return false
	EnemyActions.on_windup(e)
	return true
