class_name StageSmarts
extends RefCounted
## 이 판 전장의 적 똑똑함 (StageSmartsData, 광개토 G안 12-13). StageApply.stage가 판마다 넣고 (전장 값 없으면 null로 되돌림),
## 적 판단(EnemyBrain·EnemySteer)과 영웅 맞음(PlayerHurt)이 읽는다.

static var current: StageSmartsData = null


## 근접 동시 공격 수: 전장 값이 있으면 그것, 없으면 공통 값.
static func melee_tokens(base: int) -> int:
	return current.melee_tokens if current and current.melee_tokens > 0 else base


## 궁수 자리 거리에 더할 px.
static func ranged_keep_add() -> float:
	return current.ranged_keep_add if current else 0.0


## 영웅이 맞은 뒤 (PlayerHurt.take): 되찾을 몫을 쥐고 있고 난이도가 hunt_from 이상이면 둘레 정예가 쉬는 시간을 줄인다.
static func on_hero_hurt(p: Player) -> int:
	if current == null or current.hunt_from < 0 or p == null or not p.rally.active() or not p.is_inside_tree():
		return 0
	var n := 0
	var r2 := current.hunt_radius * current.hunt_radius
	for node in p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := node as Enemy
		if e == null or e.attack == null or e.difficulty_mode < current.hunt_from or CommanderKit.tier_of(e) != CommanderKit.Tier.ELITE:
			continue
		if e.global_position.distance_squared_to(p.global_position) <= r2:
			e.attack.hurry(current.hunt_wait)
			n += 1
	return n
