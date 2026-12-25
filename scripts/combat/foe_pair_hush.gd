class_name FoePairHush
extends RefCounted
## 협공 동안 다른 적이 쉬는 범위 (메인 12-26: 모두 쉬면 협공이 영웅의 쉬는 시간이 되어, 지옥에서 켠 쪽이 덜 맞았다).
## open_from 아래 난이도 = 외침부터 끝까지 모두 쉰다 (FoePairHerd.hush, 협공 읽는 법을 배우는 곳).
## open_from부터 = 짝이 치는 박자의 앞뒤 (open_lead ~ open_tail)에만 쉰다. 그 밖에는 졸병 무리가 원래 차례대로 온다.
## flank_from부터 = 그 창에서도 협공의 길 밖에 선 한 무리는 친다.
## 지킬 선: 협공의 예고 위에 다른 예고가 겹치지 않는다 — 길 위의 적은 언제나 새 공격을 미루고, 다른 적장의 큰 예고는 끝까지 쉬고,
## 대형의 겨눔 (영웅에게 모이는 줄)은 짝의 예고가 떠 있는 동안과 그 창에 시작하지 않는다.

const KEEP := 0.05  # 틱마다 다시 거는 멈춤 (초)

static var open_sim := false  # 재기용 (HH_AP_PAIR_OPEN=1): 자료의 난이도 대신 어려움부터 창, 지옥부터 한 무리
static var _lines_at := -INF  # 마지막으로 대형의 겨눔을 막은 시각


static func opens(p: FoePairs) -> bool:
	return FoePairLadder.level(p) >= (1 if open_sim else p.data.open_from)


static func flanks(p: FoePairs) -> bool:
	return FoePairLadder.level(p) >= (2 if open_sim else p.data.flank_from)


## 외침부터 끝까지 매 틱 (FoePairs).
static func tick(p: FoePairs) -> void:
	var hero := MetaRef.valid(p.sp.target) as Node2D
	if hero == null or not opens(p):
		FoePairHerd.hush(p)
		return
	var now := EnemyAttack.now_sec()
	var beat := on_beat(p)
	if beat:
		GruntSquads.stand_by(now)  # 창에서는 무리가 드나들지 않는다
	if beat or telling(p):
		_lines_at = now
	var flank: GruntSquads.Squad = _flank(p, hero.global_position) if beat and flanks(p) else null
	for c in p.sp.get_children():
		var o := c as Enemy
		if o == null or o == p.herder or o == p.waiter or o.attack == null or (o.data and o.data.is_boss) or o.attack.state != EnemyAttack.State.READY:
			continue
		if CommanderSpacing.spaces(o):
			o.attack.hold(p.data.hush)
		elif o.attack.cooldown_left() <= KEEP and (beat and (flank == null or GruntSquads.squad_of(o.get_instance_id()) != flank) or in_way(p, o, hero.global_position)):
			o.attack.hold(KEEP)


## 대형이 지금 새 겨눔을 미뤄야 하나 (FormationBrain). 짝이 없거나 모두 쉬는 난이도면 늘 거짓.
static func lines_held() -> bool:
	return absf(EnemyAttack.now_sec() - _lines_at) < KEEP


## 짝 가운데 하나의 예고가 떠 있나.
static func telling(p: FoePairs) -> bool:
	return [p.herder, p.waiter].any(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP)


## 짝이 치는 박자의 앞뒤인가 (돌진은 내닫는 동안 내내).
static func on_beat(p: FoePairs) -> bool:
	return [p.herder, p.waiter].any(func(e: Enemy) -> bool:
		return e.is_charging() or e.attack.strike_left() <= p.data.open_lead or (e.attack.strikes > 0 and e.attack.since_strike() < p.data.open_tail))


## 이 적이 협공의 길 위에 섰나: 뜬 예고 안이거나, 짝의 하나와 영웅 사이. 제 자리와 영웅까지의 가운데 두 곳을 본다
## (영웅의 발밑은 어느 공격이든 겹치므로 안 본다).
static func in_way(p: FoePairs, o: Enemy, hero: Vector2) -> bool:
	for at: Vector2 in [o.global_position, o.global_position.lerp(hero, 0.5)]:
		for e: Enemy in [p.herder, p.waiter]:
			if e.attack.state == EnemyAttack.State.WINDUP and not e.attack.is_shoot():
				if EnemyAttackHit.contains(e.attack, at):
					return true
			elif near_line(at, e.global_position, hero, p.data.way_px):
				return true
	return false


static func near_line(at: Vector2, from: Vector2, to: Vector2, px: float) -> bool:
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) <= px


## 창에서도 치는 한 무리: 들어와 있고 모두 길 밖에 선 무리 가운데 먼저 들어온 것 (없으면 null).
static func _flank(p: FoePairs, hero: Vector2) -> GruntSquads.Squad:
	var bad := {}
	var seen := {}
	for c in p.sp.get_children():
		var o := c as Enemy
		var s := GruntSquads.squad_of(o.get_instance_id()) if o else null
		if s and s.inside:
			seen[s] = true
			if in_way(p, o, hero):
				bad[s] = true
	var best: GruntSquads.Squad = null
	for s: GruntSquads.Squad in seen:
		if not bad.has(s) and (best == null or s.since < best.since):
			best = s
	return best
