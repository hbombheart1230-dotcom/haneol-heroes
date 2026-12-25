class_name LandingReadAuthor
extends RefCounted
## 이어 노리기 (LandingRead)에서 피한 공격의 주인 다루기: 다른 적장이 노리면 주인은 '피한 자리 다시 치기'를 쉰다 (이어서 셋 없음).
## author는 풀려 있을 수 있어 꼴을 적지 않는다.


## 벌써 이어 치는 중인가 (연타의 다음 타, 시작한 다시 치기): 그것이 둘째라 이쪽이 비킨다.
static func again(a: EnemyAttack) -> bool:
	return a.is_chaining() or (a.state == EnemyAttack.State.WINDUP and a.is_chain_hit())


static func _reads(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.RECOVER and a.data.follow_up != null and not a._skip_follow


## 노릴 적장을 찾는 동안: 주인은 친 자세로 머문다. 찾으면 그 적장이, 못 찾고 접으면 주인이 다시 친다. 벌써 이어 치는 중이면 false.
static func linger(author) -> bool:
	if not LandingRead._alive(author):
		return true
	var a: EnemyAttack = author.attack
	if again(a):
		return false
	if _reads(a) and a.data.follow_if_evaded:
		a._timer = maxf(a._timer, 0.05)
	return true


## 노려보는 동안: 주인은 이번 다시 치기를 쉰다. 못 말리는 이어치기 (연타)면 false.
static func hold(author) -> bool:
	if not LandingRead._alive(author):
		return true
	var a: EnemyAttack = author.attack
	if again(a):
		return false
	if not _reads(a):
		return true
	if not a.data.follow_if_evaded:
		return false
	a._skip_follow = true
	a._cooldown = a.data.cooldown
	return true
