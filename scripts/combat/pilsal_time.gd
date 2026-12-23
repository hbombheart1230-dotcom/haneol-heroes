class_name PilsalTime
extends RefCounted
## 필살의 마지막 타까지 남은 시간 (12-23): 사슬이 긴 필살(모용희 눈보라 셋, 갈다합 고리 셋)에서 '삼·이·일'이 앞 타들 사이에 다 지나가고,
## 붉은 범위가 앞 타들의 원과 겹쳐 뜨던 것 — 둘 다 이 시간을 본다. 앞 타의 예고·쉼은 자료 값으로 어림하고, 타마다 다시 잰다.


static func left(e: Enemy) -> float:
	var b := BossBigBeat.of(e)
	var a := e.attack if e else null
	if b == null or a == null or a.data == null or not b.in_chain(a.data):
		return INF
	var f := BossFrame.of(e)
	return chain_left(a.data, a.state, a._timer, maxf(a.hold_left, a._cooldown), f.pilsal_final_windup if f else 0.0)


## 순수: 지금 타 d가 state(예고·회복·쉼)이고 timer초 남았을 때, 사슬의 마지막 타가 닿기까지. final = 마지막 타의 예고 (0 = 자료대로).
static func chain_left(d: EnemyAttackData, state: int, timer: float, wait: float, final: float) -> float:
	var t := 0.0
	match state:
		EnemyAttack.State.WINDUP:
			t = maxf(timer, 0.0)
		EnemyAttack.State.RECOVER:
			t = maxf(timer, wait)
			d = d.follow_up
			if d == null:
				return INF
			t += _windup(d, final)
		_:
			t = maxf(wait, 0.0) + _windup(d, final)
	for i in 8:
		if d.follow_up == null:
			break
		t += maxf(d.recovery, d.follow_gap)
		d = d.follow_up
		t += _windup(d, final)
	return t


static func _windup(d: EnemyAttackData, final: float) -> float:
	return final if d.follow_up == null and final > 0.0 else d.windup
