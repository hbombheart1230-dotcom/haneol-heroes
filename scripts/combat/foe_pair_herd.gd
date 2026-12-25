class_name FoePairHerd
extends RefCounted
## 협공 '몰고 기다렸다 치기' (data/pairs/herd_ambush.tres)의 차례. foe_pairs.gd에서 나눔 (400줄).
## 외침의 문 (메인 12-25): 네 협공 모두 다른 적장의 예고·돌진이 끝난 뒤에 외친다 — 외친 뒤 미루면 거짓 외침이 된다.

static var no_wait := false  # 봇 전후 재기용 (HH_AP_PAIR_NOWAIT): 외침·몰이가 다른 예고를 안 기다리던 때 그대로
static var instead_sim := false  # 재기용 (HH_AP_PAIR_INSTEAD=1)


## 지금 외쳐도 되나. 다른 예고가 떠 있으면 틱마다 다시 본다 (버리지 않는다). quiet_wait초가 지나도 안 비면 새 공격을 잠깐 막아 차례를 만든다
## — 적장이 셋 이상이라 예고가 잇달아도 협공이 나오게. 그래도 give_up초 안에 안 비면 (막지 않는 대장) 풀고 처음부터 다시 기다린다.
static func clear_to_call(p: FoePairs, delta: float) -> bool:
	if no_wait or FoePairMoves.quiet(p):
		p.waited = 0.0
		stop_ready(p)
		return true
	p.waited += delta
	if p.waited > p.data.quiet_wait + p.data.give_up:
		p.waited = 0.0
	elif p.waited > p.data.quiet_wait:
		hush(p)
		for e: Enemy in [p.herder, p.waiter]:
			e.attack.hold(p.data.hush)
	return false


## 외칠 채비 (메인 12-25): 쉼이 끝나기 직전 ready_time초부터 둘은 제 공격을 새로 시작하지 않고, 영웅 둘레로 서로 벌어지며 걷는다
## — 외칠 차례에 하나가 제 공격 중이라 협공이 거의 안 서던 것 (지옥 4물결 20판에 4판). 이미 시작한 공격·이어치기는 끝까지. ready_max초가 지나도 못 외치면 푼다.
static func get_ready(p: FoePairs, hero: Node2D) -> void:
	var d := p.data
	var land := LandingRead.of(p.sp)
	if p.left > d.ready_time or p.left < -d.ready_max or FoePairLadder.spent(p) or not p._boss_ok() \
			or p.herder.global_position.distance_to(hero.global_position) > d.start_range or (land and land.step != LandingRead.Step.IDLE):
		stop_ready(p)
		return
	var a := p.herder.global_position - hero.global_position
	var b := p.waiter.global_position - hero.global_position
	var turn := deg_to_rad(d.ready_turn) * (1.0 if a.angle_to(b) >= 0.0 else -1.0)
	var wide := absf(a.angle_to(b)) > deg_to_rad(d.ready_wide)  # 다 벌어졌으면 함께 같은 쪽으로 돈다 (제자리에서 떨지 않게)
	for e: Enemy in [p.herder, p.waiter]:
		if e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or p.dazed.has(e):
			e.remove_meta(FoePairMoves.GOAL)
			continue
		e.attack.hold(0.1)
		var off := a.rotated(turn if wide else -turn) if e == p.herder else b.rotated(turn)
		var at := hero.global_position + off.normalized() * clampf(off.length(), d.ready_shooter if FoePairMoves.ranged(e) else d.ready_near, d.ready_far)
		e.set_meta(FoePairMoves.GOAL, [p.sp.bounded(at), d.ready_speed, d.ready_near * 0.8, false])


## 앞뒤 가위가 자리를 못 잡았다 (place_max초): 미루지 않고 몰이가 선 자리에서 바로 이 협공의 쓸기로 이어 친다 (외쳤으면 친다, 메인에 낸 안 12-26 —
## 지옥 192판에서 앞뒤 가위의 넷 가운데 하나가 한 번도 못 치고 미뤄졌다). 거짓 = 할 수 없음 (꺼짐·쓸기가 안 닿음·화면 밖·instead_max초 넘게 다른 예고).
static func instead(p: FoePairs, hero: Node2D) -> bool:
	if not (p.data.instead or instead_sim) or p.move.kind != FoePairMoveData.Kind.PINCER or p.left <= -p.data.instead_max:
		return false
	var hit := p.sized(p.data.herd, p.herder)
	if p.herder.global_position.distance_to(hero.global_position) > hit.length or not FoePairMoves._seen(p, p.herder) or not FoePairMoves._seen(p, p.waiter):
		return false
	if not FoePairMoves.quiet(p) or p.herder.attack.state != EnemyAttack.State.READY:
		return true  # 다른 적장의 예고가 끝나기를 잠깐 기다린다
	if not p.start_first(hit, hero):
		return true
	for e: Enemy in [p.herder, p.waiter]:
		FoePairMoves.clear(e)
	p.waiter.set_meta(BossPilsalAnswer.STAND, true)
	p.move = FoePairLadder.herd(p)
	p.spot = hero.global_position
	p.axis = -p.herder.attack.aim_dir
	return true


static func stop_ready(p: FoePairs) -> void:
	p.herder.remove_meta(FoePairMoves.GOAL)
	p.waiter.remove_meta(FoePairMoves.GOAL)


## 짝이 아닌 적 (대장 빼고)은 새 공격을 미룬다. 이미 뜬 예고는 그대로 친다.
static func hush(p: FoePairs) -> void:
	GruntSquads.stand_by(EnemyAttack.now_sec())  # 졸병 무리의 차례도 멈춘다 (안 그러면 조용하다고 못 칠 무리를 들여보낸다)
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
