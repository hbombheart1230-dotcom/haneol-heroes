class_name FoePairHerd
extends RefCounted
## 협공 '몰고 기다렸다 치기' (data/pairs/herd_ambush.tres)의 차례. foe_pairs.gd에서 나눔 (400줄, 동작 같음).


static func tick(p: FoePairs, hero: Node2D) -> void:
	var herder := p.herder
	var waiter := p.waiter
	var data := p.data
	match p.step:
		FoePairs.Step.CALL:
			waiter.attack.hold(0.3)
			herder.attack.hold(0.1)
			if p.left <= 0.0 and not p.start_first(p.sized(data.herd, herder), hero) and p.left <= -data.give_up:
				p.rest(data.every * 0.5)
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
