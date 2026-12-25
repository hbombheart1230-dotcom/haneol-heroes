class_name FoePairHerd
extends RefCounted
## 협공 '몰고 기다렸다 치기' (data/pairs/herd_ambush.tres)의 차례. foe_pairs.gd에서 나눔 (400줄).
## 외침의 문 (메인 12-25): 네 협공 모두 다른 적장의 예고·돌진이 끝난 뒤에 외친다 — 외친 뒤 미루면 거짓 외침이 된다.

static var no_wait := false  # 봇 전후 재기용 (HH_AP_PAIR_NOWAIT): 외침·몰이가 다른 예고를 안 기다리던 때 그대로


## 지금 외쳐도 되나. 다른 예고가 떠 있으면 틱마다 다시 본다 (버리지 않는다). quiet_wait초가 지나도 안 비면 새 공격을 잠깐 막아 차례를 만든다
## — 적장이 셋 이상이라 예고가 잇달아도 협공이 나오게. 그래도 give_up초 안에 안 비면 (막지 않는 대장) 풀고 처음부터 다시 기다린다.
static func clear_to_call(p: FoePairs, delta: float) -> bool:
	if no_wait or FoePairMoves.quiet(p):
		p.waited = 0.0
		return true
	p.waited += delta
	if p.waited > p.data.quiet_wait + p.data.give_up:
		p.waited = 0.0
	elif p.waited > p.data.quiet_wait:
		hush(p)
		for e: Enemy in [p.herder, p.waiter]:
			e.attack.hold(p.data.hush)
	return false


## 짝이 아닌 적 (대장 빼고)은 새 공격을 미룬다. 이미 뜬 예고는 그대로 친다.
static func hush(p: FoePairs) -> void:
	for c in p.sp.get_children():
		var o := c as Enemy
		if o and o != p.herder and o != p.waiter and o.attack and not (o.data and o.data.is_boss):
			o.attack.hold(p.data.hush)


static func tick(p: FoePairs, hero: Node2D) -> void:
	var herder := p.herder
	var waiter := p.waiter
	var data := p.data
	match p.step:
		FoePairs.Step.CALL:
			waiter.attack.hold(0.3)
			herder.attack.hold(0.1)
			if p.left <= 0.0 and not ((no_wait or FoePairMoves.quiet(p)) and p.start_first(p.sized(data.herd, herder), hero)) and p.left <= -data.give_up:
				p.delay()  # 외치는 사이 대장이 예고를 냈다 등: 버리지 않고 retry초 뒤 다시
		FoePairs.Step.HERD:
			waiter.attack.hold(0.3)
			if p.struck(herder):  # 몰이의 공격이 떨어졌다 → 짝의 차례 (예고는 이제부터: 둘이 겹치지 않는다)
				p.restore_first()
				var hit := p.ambush_for(waiter)
				waiter.remove_meta(BossPilsalAnswer.STAND)
				if not p.start_second(p.sized(hit, waiter) if hit == data.ambush else hit, hero, Vector2.INF, hit == data.ambush):
					p.rest(data.every)
			elif herder.attack.state == EnemyAttack.State.READY:  # 예고가 끊겼다 (받아치기 등): 조용히 미룸
				p.delay()
		FoePairs.Step.AMBUSH:
			if p.struck(waiter):  # 쳤다·쐈다
				p.finish()
			elif waiter.attack.state == EnemyAttack.State.READY:  # 짝의 예고가 끊겼다
				p.delay()
