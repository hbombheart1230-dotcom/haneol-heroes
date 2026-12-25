class_name LandingReadAuthor
extends RefCounted
## 이어 노리기 (LandingRead)에서 피한 공격의 주인과 차례 다루기. 피한 뒤의 공격은 하나뿐: 다른 적장의 이어 노리기이거나, 주인의 '피한 자리 다시 치기'이거나, 그 사이 친 누군가의 공격.
## 찾는 동안 주인의 다시 치기는 채비된 채 기다린다 (빈틈 자세가 아니라 피해 덤이 없다). 노리는 적장이 정말 예고를 시작할 때만 쉰다.
## author는 풀려 있을 수 있어 꼴을 적지 않는다.

const DONE := &"landing_read_done"  # 이번에 치고 나면 다시 치기 없음 (한 번)


## 둘째 공격이 벌써 나왔거나 못 말리나: "" = 아직. again = 주인이 이어 치는 중, struck = 피한 뒤 다른 적장·대장이 이미 쳤다.
## 아직이면 주인의 다시 치기를 붙잡아 둔다.
static func taken(r: LandingRead, age: float) -> String:
	if struck(r, age):
		return "struck"
	if not LandingRead._alive(r.author):
		return ""
	var a := r.author.attack
	if (a.state == EnemyAttack.State.WINDUP and a.is_chain_hit()) or (a.is_chaining() and not waits(a)):
		return "again"
	if waits(a):
		a.hold(0.1)
	return ""


## 다시 치기가 채비된 채 기다리는 중인가.
static func waits(a: EnemyAttack) -> bool:
	return a.is_chaining() and a.state == EnemyAttack.State.READY and a.data.has_meta(CommanderKit.READ)


static func struck(r: LandingRead, age: float) -> bool:
	for c in r.sp.get_children():
		var e := c as Enemy
		if e and e != r.author and LandingRead._alive(e) and CommanderSpacing.spaces(e) and e.attack and e.attack.strikes > 0 and e.attack.since_strike() < age:
			return true
	return false


## 노리는 적장의 예고가 섰다: 주인도 다른 적장도 남은 이어치기를 쉰다 (붙잡아 두었다가 한참 뒤 셋째로 나오지 않게).
static func rest_all(r: LandingRead) -> void:
	for c in r.sp.get_children():
		var e := c as Enemy
		if e and e != r.reader and LandingRead._alive(e) and e.attack and CommanderSpacing.yields(e):
			rest(e.attack)


static func rest(a: EnemyAttack) -> void:
	if a.is_chaining() and a.state == EnemyAttack.State.READY:
		_give_up(a)
	elif a.state == EnemyAttack.State.RECOVER and a.data.follow_up != null and not a._skip_follow:
		a._skip_follow = true
		a._cooldown = a.data.cooldown


## 접었다: 주인이 다시 친다. 그 사이 다른 적장이 쳤거나 협공이 시작했거나 (second: 그것이 둘째다) 너무 묵었으면 (EnemyAttackPhase.STALE_CHAIN) 다시 치기를 버린다.
## 쉬는 것은 '피한 자리 다시 치기'뿐이다: 이어 노리기가 안 나온 때 제 이어치기 (한 걸음 더)와 이미 떠 있던 다른 적장의 예고는 원래 게임 그대로 둔다.
static func release(author, second: bool) -> void:
	if not LandingRead._alive(author):
		return
	var a: EnemyAttack = author.attack
	if second and a.state == EnemyAttack.State.WINDUP and a.data.follow_if_evaded:
		a.set_meta(DONE, true)  # 피한 예고가 아직 안 쳤다: 치고 나서 쉰다 (EnemyAttackPhase.land)
	elif second and (waits(a) or (a.state == EnemyAttack.State.RECOVER and a.data.follow_if_evaded)):
		rest(a)
	elif waits(a) and a.since_strike() > a._recover_total + EnemyAttackPhase.STALE_CHAIN:
		_give_up(a)


## 이어 노리는 동안과 그 빈틈에는 다른 정예의 털어내기 (Brace)도 기다린다: 셋째 공격이 되고, 영웅을 예고 안으로 도로 민다. 대장은 그대로.
static func quiet(e: Enemy) -> bool:
	var r := LandingRead.of(e.get_parent())
	return r != null and e != r.reader and CommanderSpacing.yields(e) \
		and (r.step == LandingRead.Step.LOOK or r.step == LandingRead.Step.TELL or (r.step == LandingRead.Step.AFTER and r.left > 0.0))


static func _give_up(a: EnemyAttack) -> void:
	var gap := a.data.cooldown
	a._chained = false
	AttackSwap.restore(a, ChainRestart.next(a, a._last_dist))
	a._cooldown = gap
