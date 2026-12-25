class_name FoePairLadder
extends RefCounted
## 협공의 난이도 사다리 (사용자 12-25 "협공도 보통 어려움 지옥에 따라 다르고 어렵게"). 피해·예고 시간은 그대로, 박자 수와 읽을 거리로 어려워진다.
## 보통 = 두 박자 (처음 겨눈 줄 그대로, 옆으로 한 번이면 둘 다 빗나감). 첫 전장 넷에서는 한 판에 한 번, 가장 쉬운 것 하나.
## 어려움 = 뒤에 치는 쪽이 영웅이 내린 자리를 보고 겨눈다 (한 번 더 움직여야 함). 내닫는 중이면 내린 뒤에 겨눈다.
## 지옥 = 그 뒤 먼저 친 쪽이 다가와 다른 꼴로 세 번째 (옆으로 걷기가 아니라 물러서기). 졸병 줄이 한쪽을 막고 다른 쪽은 비운다. 끊으면 둘 다 더 오래 휘청인다.
## 지옥의 세 번째는 종류마다 다른 답 (메인 12-25): 앞뒤 가위 = 물러서기 · 방패와 활 = 때려서 끊기 · 번갈아 돌진 = 옆으로 돌기 · 몰이 = 파고들기.
## 예고는 늘 하나씩. 다시 겨눈 것·세 번째는 난이도의 숨은 예고를 안 쓰고 바닥 예고를 처음부터 끝까지 보인다. 수치는 FoePairMoveData·FoePairData.

const LANE := &"foe_pair_lane"  # 줄에 선 졸병
const CUT := &"foe_pair_cut"  # 예고가 뜬 뒤 깨진 수 (첫 전장의 한 번을 보인 것으로 셈)


static func level(p: FoePairs) -> int:
	return maxi(p.herder.difficulty_mode, 0) if FoePairs._alive(p.herder) else 0


static func reaims(p: FoePairs) -> bool:
	return p.move != null and p.move.reaim_from >= 0 and level(p) >= p.move.reaim_from


static func has_third(p: FoePairs) -> bool:
	return p.move != null and p.move.third != null and level(p) >= p.move.third_from


## '몰고 기다렸다 치기'의 종류 자료: 어려움부터 herd_more, 보통은 null (FoePairHerd 그대로).
static func herd(p: FoePairs) -> FoePairMoveData:
	var m := p.data.herd_more
	return m if m and level(p) >= m.reaim_from else null


## 번갈아 돌진: 첫 돌진에서 영웅이 비킨 쪽 (첫 기마가 온 축에서, 1·-1, 거의 안 비켰으면 0).
static func dodged_side(p: FoePairs, hero: Node2D) -> float:
	var off := p.axis.cross(hero.global_position - p.spot)
	return signf(off) if absf(off) > 30.0 else 0.0


## 둘째 기마가 비킨 쪽에 왔나 (어려움부터). side_wait초를 넘게는 안 기다린다.
static func on_dodged_side(p: FoePairs, hero: Node2D) -> bool:
	if not reaims(p) or p.left <= -p.move.side_wait:
		return true
	var side := dodged_side(p, hero)
	return side == 0.0 or side == signf(p.axis.cross(p.waiter.global_position - hero.global_position))


## 방패를 밀친 것이 아니라 돌아갔나.
static func went_around(p: FoePairs, hero: Node2D) -> bool:
	return not FoePairMoves.pushed(p) and FoePairMoves.guard_lost(p, hero)


## 몸 둘레 빛 (메인 12-25): 바닥 예고가 없는 협공 예고 (지옥의 첫 찌르기)는 창을 뒤로 뺀 동안 몸 둘레가 호박빛이고, 졸병·기술 그림 위로 올라온다.
## 치기 직전의 몸 전체 번쩍 (때를 아는 신호)은 그대로.
## 휘청임을 넘기고 다시 외친 뒤 겨누기까지도 둘 다 켠다 (머리 위 표식만으로는 화면 가장자리에서 묻혔다, 촬영 12-26).
static func body_light(p: FoePairs) -> void:
	var again := p.step == FoePairs.Step.TURN and p.beat == 2 and p.stumble == 2
	for e: Enemy in [p.herder, p.waiter]:
		light(e, again or e.attack.state == EnemyAttack.State.WINDUP and e.attack.data.has_meta(FoePairs.MINE) and (e.attack.data.has_meta(EnemySprite.CUT_ME) \
			or not TellShowData.get_default().floor_visible(e.attack, e.difficulty_mode) and TellShowData.get_default().no_floor(e.difficulty_mode)))


static func light(e: Enemy, on: bool) -> void:
	if on == e.has_meta(EnemySprite.TOLD):
		return
	if on:
		e.set_meta(EnemySprite.TOLD, e.z_index)
		e.z_index = maxi(e.z_index, EnemySprite.TOLD_Z)
	else:
		e.z_index = e.get_meta(EnemySprite.TOLD)
		e.remove_meta(EnemySprite.TOLD)


## 첫 전장의 보통인가 (적장 사냥은 전장을 빌려 쓸 뿐이라 아님).
static func gentle(p: FoePairs) -> bool:
	return p.calm and not FoeHunt.on()


## 첫 전장의 보통: 이 판의 몫을 다 보였나 (끝났거나, 예고가 뜬 뒤 깨진 것만 센다).
static func spent(p: FoePairs) -> bool:
	return gentle(p) and p.done + int(p.get_meta(CUT, 0)) >= p.data.calm_times


## 박자 사이 (Step.TURN): beat 2 = 뒤에 치는 쪽이 내린 자리를 본다, 3 = 먼저 친 쪽이 다가선다.
static func turn(p: FoePairs, beat: int) -> void:
	p.step = FoePairs.Step.TURN
	p.beat = beat
	p.left = p.move.look_time


## 어려움부터: 둘째 겨눔 전에 방패가 휘청이면 한 번은 넘긴다 (메인 12-26: 광역 기술에 휩쓸려 거의 늘 첫 겨눔에서 끝났다).
## 그 살은 안 날아가고, 방패는 휘청인 동안 그대로 더 맞고, 풀린 뒤 again_wait초 뒤에 다시 겨눈다. 둘째 겨눔부터는 깨진다. 넘기는 중이면 true.
static func stumbled(p: FoePairs) -> bool:
	if p.move == null or p.move.kind != FoePairMoveData.Kind.SHIELD or not reaims(p) or FoePairs._shaken(p.waiter):
		return false
	var first := p.step == FoePairs.Step.AMBUSH and p.beat == 1
	if p.stumble == 2 or not (first or p.step == FoePairs.Step.TURN and p.beat == 2):
		return false
	p.stumble = 1
	if first:
		if p.waiter.attack.state == EnemyAttack.State.WINDUP:
			p.waiter.attack.cancel()
		p.restore_second()
		turn(p, 2)
	p.left = p.move.again_wait
	return true


static func tick(p: FoePairs, hero: Node2D) -> void:
	FoePairMoves._hold(p)
	if p.step == FoePairs.Step.THIRD:
		if cut(p):
			p.break_by_hero()  # 때려서 끊었다: 둘 다 길게 휘청
			return
		if p.struck(p.herder) or p.herder.attack.state == EnemyAttack.State.READY:  # 떨어졌거나 끊겼다: 어느 쪽이든 때릴 틈 (끊은 것이 손해가 되지 않게)
			p.restore_first()
			var open := p.move.third_open
			p.finish()
			for e: Enemy in [p.herder, p.waiter]:  # 세 박자 뒤는 때릴 틈: 제 공격이 네 번째 박자처럼 이어지지 않게 (촬영 12-25)
				e.attack.hold(open)
		return
	var body := hero as Player
	var ready: bool = p.left <= 0.0 and not (body and body.is_dashing()) and FoePairMoves.quiet(p)
	if p.beat == 2:
		follow(p, hero)
		if p.stumble == 1 and not FoePairs._shaken(p.herder):
			p.stumble = 2
			FoePairLook.again(p, p.move.again_wait)  # 다시 온다: 외침 몸짓과 한패 표식 (글은 없음)
		if ready and FoePairMoves._seen(p, p.waiter) and FoePairs._ready_for(p.waiter):
			if p.move.kind == FoePairMoveData.Kind.SHIELD:
				p.shove_px = 0.0
				p.spot = p.herder.global_position
				p.axis = p.spot - p.waiter.global_position  # 방패는 새 자리 앞으로 따라간다
			FoePairMoves._second(p, hero, hero.global_position)
			tell_whole(p.waiter)
		elif p.left <= -p.move.look_max:
			p.delay()
		return
	var m := p.move
	var off := p.herder.global_position - hero.global_position
	FoePairMoves._to(p, p.herder, FoePairMoves._in_view(p, hero.global_position + off.normalized() * m.third_dist))
	var far := m.third.length if m.third.kind == EnemyAttackData.Kind.CHARGE else m.third.radius
	var near := m.third.ring_inner + 20.0 if m.third.ring_inner > 0.0 else 0.0  # 고리는 영웅이 이미 안쪽이면 물음이 아니다
	if ready and off.length() <= far - m.third_reach and off.length() >= near and not p.waiter.is_charging() and FoePairs._ready_for(p.herder) and FoePairMoves._seen(p, p.herder):
		FoePairMoves.clear(p.herder)
		if p.start_first(p.sized(m.third, p.herder), hero):
			p.step = FoePairs.Step.THIRD
			p.cuts = 0
			p.cut_hp = p.herder.health.current
			if m.third_cut > 0:
				p.herder.attack.data.set_meta(EnemySprite.CUT_ME, true)  # 깜빡이는 몸 둘레 = 지금 때려라 (몸빛 곱하기는 흰 털옷에서 안 보였다, 촬영 12-25)
			tell_whole(p.herder)  # 못 냈으면 (안내 띠 등) third_max까지 다시 해 본다
	elif p.left <= -m.third_max:  # 멀리 벗어났다: 세 번째 없이 끝 (그것도 답이다)
		p.finish()


## 다시 겨누는 동안 방패가 정말 밀렸나: 밀린 힘으로 간 거리만 센다. 자리에서 벗어난 거리로 재면 영웅을 비켜 도느라 늦은 방패도 밀린 것이 된다 (독립 검토 12-26).
static func shoved(p: FoePairs, delta: float) -> bool:
	var e := p.herder
	p.shove_px = maxf(p.shove_px + (e.knockback.length() - p.move.shove_back) * delta, 0.0)
	return p.shove_px > p.move.push_px or e.launch.active() and e.launch.reach() > p.move.push_px


## 세 번째 예고 동안 치는 쪽을 third_cut번 때렸나 (한 틱에 여러 번 맞아도 하나).
static func cut(p: FoePairs) -> bool:
	var hp: int = p.herder.health.current
	if hp < p.cut_hp:
		p.cuts += 1
	p.cut_hp = hp
	return p.move.third_cut > 0 and p.cuts >= p.move.third_cut and p.herder.attack.state == EnemyAttack.State.WINDUP


## 뒤에 치는 쪽이 비킨 영웅을 따라 자리를 옮긴다: 지금 있는 쪽에서 back_dist, 화면 안 (서 있으면 영웅이 비킨 만큼 화면 밖으로 밀려 둘째가 안 나왔다, 촬영 12-25).
static func follow(p: FoePairs, hero: Node2D) -> void:
	var off := p.waiter.global_position - hero.global_position
	var dir := off.normalized() if off.length_squared() > 1.0 else -p.axis
	FoePairMoves._to(p, p.waiter, FoePairMoves._in_view(p, hero.global_position + dir * p.move.back_dist))


## 바닥 예고를 처음부터 끝까지 (어려움의 늦은 예고·지옥의 숨은 예고를 안 씀). 지금 예고 중일 때만.
static func tell_whole(e: Enemy) -> void:
	if FoePairs._alive(e) and e.attack.state == EnemyAttack.State.WINDUP:
		e.attack.set_meta(TellShowData.RINGED, e.attack.data)


## 지옥: 졸병이 영웅 옆 한쪽에 줄을 선다 (앞뒤 축과 나란히). 넓은 쪽은 비우고 거기 있던 졸병부터 줄로. 양쪽 다 좁거나 졸병이 적으면 없음.
static func line_up(p: FoePairs, hero: Node2D) -> void:
	var kept := p.open_side  # 예고 직전에 영웅 자리로 다시 세울 때도 비운 쪽은 그대로
	release(p)
	var m := p.move
	if m == null or m.lane_from < 0 or level(p) < m.lane_from:
		return
	var at := hero.global_position
	var side := p.axis.orthogonal()
	var open := side if room(p, at, side) >= room(p, at, -side) else -side
	if kept != Vector2.ZERO and room(p, at, kept) >= m.open_px:
		open = kept
	if room(p, at, open) < m.open_px:
		return
	var near: Array[Enemy] = []
	for c in p.sp.get_children():
		var e := c as Enemy
		if e and grunt(p, e) and e.global_position.distance_to(at) <= m.lane_find:
			near.append(e)
	if near.size() < m.lane_min:
		return
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return (a.global_position - at).dot(open) > (b.global_position - at).dot(open))
	for i in mini(near.size(), m.lane_max):
		var row := i / m.lane_row
		var col := i % m.lane_row
		var wide: int = mini(m.lane_row, mini(near.size(), m.lane_max) - row * m.lane_row)
		var spot := at - open * (m.lane_dist + row * m.lane_gap) + p.axis * (col - (wide - 1) * 0.5) * m.lane_gap
		near[i].set_meta(LANE, true)
		near[i].set_meta(FoePairMoves.GOAL, [p.sp.bounded(spot), m.lane_speed, m.keep_px, false])
	p.open_side = open


## 줄에 설 수 있는 졸병인가: 짝·적장·대장이 아니고, 혼자 걷고, 예고 중이 아니다.
static func grunt(p: FoePairs, e: Enemy) -> bool:
	return e != p.herder and e != p.waiter and FoePairs._alive(e) and e.data and not e.data.is_elite and not e.data.is_boss and e.data.boss_feel == null \
		and e.data.move_speed > 0.0 and e.formation == null and not SpawnEntry.rising(e) and not e.has_meta(EnemyDeathPose.META) \
		and e.attack != null and e.attack.state != EnemyAttack.State.WINDUP and not e.is_charging()


## at에서 dir 쪽으로 걸을 수 있는 거리 (px, open_px까지만 본다).
static func room(p: FoePairs, at: Vector2, dir: Vector2) -> float:
	var px := 0.0
	while px < p.move.open_px:
		var to := at + dir * (px + 20.0)
		if p.sp.bounded(to).distance_to(to) > 2.0:
			break
		px += 20.0
	return px


## 줄을 푼다 (협공이 끝나거나 깨지거나 미뤄질 때).
static func release(p: FoePairs) -> void:
	p.open_side = Vector2.ZERO
	for one in [p.herder, p.waiter]:
		if one != null and is_instance_valid(one):
			light(one, false)
	if not is_instance_valid(p.sp):
		return
	for c in p.sp.get_children():
		if c.has_meta(LANE):
			c.remove_meta(LANE)
			c.remove_meta(FoePairMoves.GOAL)


## 깨졌다: who가 머뭇거린다. 지옥에서 협공 중에 깨면 남은 둘 다, 더 오래 (깨는 보람도 난이도만큼).
static func daze(p: FoePairs, who: Enemy) -> void:
	var d := p.data
	var lv := level(p) if FoePairs._alive(p.herder) else (maxi(who.difficulty_mode, 0) if FoePairs._alive(who) else 0)
	var paid := lv >= d.daze_both_from and p.step != FoePairs.Step.REST  # 쉬는 동안 하나를 쓰러뜨린 것은 예전 그대로
	var secs := d.daze_long if paid else d.hesitate
	if not p.step in [FoePairs.Step.REST, FoePairs.Step.CALL, FoePairs.Step.PLACE]:
		p.set_meta(CUT, int(p.get_meta(CUT, 0)) + 1)
	if p.dazed.has(who):  # 길게 휘청이는 중에 짝이 쓰러졌다: 남은 만큼은 그대로
		secs = maxf(secs, p.daze_left)
	p.dazed = [who]
	if paid:
		p.dazed = [p.herder, p.waiter]
	for one in p.dazed:
		if FoePairs._alive(one):
			one.attack.hold(secs)
			one.set_meta(BossPilsalAnswer.STAND, true)
	p.daze_left = secs


static func daze_tick(p: FoePairs, delta: float) -> void:
	if p.dazed.is_empty():
		return
	p.daze_left -= delta
	if p.daze_left <= 0.0:
		for one in p.dazed:
			if FoePairs._alive(one):
				one.remove_meta(BossPilsalAnswer.STAND)
		p.dazed = []
