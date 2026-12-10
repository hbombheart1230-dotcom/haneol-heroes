class_name ReadMoves
extends RefCounted
## 물결 3 정예 수 둘 (EnemyTraitData BACKSTAB·HAZARD_AVOID, 2026-12-04 메인 A안: 새 적 없이 졸병 성질로).
## 어디로 가느냐만 바꾼다 — 빠르기·체력·피해·예고 길이 그대로. 단계: 뒤잡기 = 어려움(영웅 읽기), 장치 피하기 = 지옥(함께 싸우기)
## (build/plan/boss_difficulty_tools_12-04.md 결). 판단은 순수 함수로 나눠 시험에서 직접 부른다.


## 전장 성질 가운데 이 적 id에 붙는 것 (EnemyTraitData.for_ids).
static func for_id(list: Array[EnemyTraitData], id: StringName) -> Array[EnemyTraitData]:
	var out: Array[EnemyTraitData] = []
	for t in list:
		if t and t.for_ids.has(String(id)):
			out.append(t)
	return out


## 영웅이 등졌는지: 영웅이 보는 쪽 look과 영웅→적 방향 사이 각이 cone_deg보다 크면.
static func turned_away(look: Vector2, hero: Vector2, me: Vector2, cone_deg: float) -> bool:
	var to := me - hero
	if look == Vector2.ZERO or to == Vector2.ZERO:
		return false
	return absf(rad_to_deg(look.angle_to(to))) > cone_deg


## 영웅 등 뒤 자리 (보는 쪽 반대로 gap).
static func back_spot(hero: Vector2, look: Vector2, gap: float) -> Vector2:
	return hero - look.normalized() * gap


## 뒤잡기: 영웅이 등졌고 backstab_range 안이면 dir 빠르기 그대로 등 뒤 자리로. 자리에 닿았으면(gap 절반 안) 그대로 (공격은 원래 대로).
static func backstab_dir(dir: Vector2, me: Vector2, hero: Vector2, look: Vector2, t: EnemyTraitData) -> Vector2:
	if dir == Vector2.ZERO or me.distance_to(hero) > t.backstab_range or not turned_away(look, hero, me, t.backstab_cone_deg):
		return dir
	var to := back_spot(hero, look, t.backstab_gap) - me
	if to.length() <= t.backstab_gap * 0.5:
		return dir
	return to.normalized() * dir.length()


## 장치 피하기: look_px 앞이 위험하면 side 쪽부터 ±turn_deg, ±2·turn_deg로 돌려 안전한 쪽을 고른다. 다 막혔으면 그대로.
static func avoid_dir(dir: Vector2, me: Vector2, look_px: float, turn_deg: float, side: float, danger: Callable) -> Vector2:
	if dir == Vector2.ZERO:
		return dir
	var n := dir.normalized()
	if not danger.call(me + n * look_px):
		return dir
	for k in [1.0, -1.0, 2.0, -2.0]:
		var d := n.rotated(deg_to_rad(turn_deg * k * side))
		if not danger.call(me + d * look_px):
			return d * dir.length()
	return dir


## 영웅이 보는 쪽 (칠 때 적 쪽으로 돌린 그림 쪽이 있으면 그것: 사람이 '등졌다'고 보는 쪽).
static func hero_look(p: Player) -> Vector2:
	return p.look_dir if p.look_hold > 0.0 and p.look_dir != Vector2.ZERO else p.facing


static func backstab(e: Enemy, chase: Vector2, t: EnemyTraitData) -> Vector2:
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return chase
	return backstab_dir(chase, e.global_position, p.global_position, hero_look(p), t)


static func avoid(e: Enemy, chase: Vector2, t: EnemyTraitData) -> Vector2:
	if not e.is_inside_tree():
		return chase
	var list := e.get_tree().get_nodes_in_group(StepGuard.GROUP)
	if list.is_empty():
		return chase
	var side := 1.0 if e._seed_id() % 2 == 0 else -1.0
	var danger := func(at: Vector2) -> bool: return StepGuard.danger_at(list, at, 0.0) or BossMark._armed_at(list, at)
	return avoid_dir(chase, e.global_position, t.avoid_look, t.avoid_turn_deg, side, danger)


## 방패 벽 칸: 같은 아군을 지키는 같은 종류 졸병 사이 차례(인스턴스 id 순) → 0, +1, -1, +2, -2 … (겹치지 않고 한 줄).
static func slot_of_rank(rank: int) -> int:
	return 0 if rank <= 0 else (rank + 1) / 2 * (1 if rank % 2 == 1 else -1)


static func wall_slot(e: Enemy, ally: Node2D, t: EnemyTraitData) -> int:
	var rank := 0
	var me := e.get_instance_id()
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o == e or o.data == null or o.data.id != e.data.id or o.health.is_dead():
			continue
		if o.get_instance_id() < me and o.global_position.distance_to(ally.global_position) <= t.ally_radius:
			rank += 1
	return slot_of_rank(rank)


## 길막기 (방패병): 영웅이 걷는 중이면 dir 빠르기 그대로 영웅 앞(걷는 쪽 ahead px) 자리로. 서 있거나 느리면 그대로.
static func block_path_dir(dir: Vector2, me: Vector2, hero: Vector2, hero_vel: Vector2, t: EnemyTraitData) -> Vector2:
	if dir == Vector2.ZERO or hero_vel.length() < t.block_min_speed:
		return dir
	var to := hero + hero_vel.normalized() * t.block_ahead - me
	return dir if to.length() < 8.0 else to.normalized() * dir.length()


static func block_path(e: Enemy, chase: Vector2, t: EnemyTraitData) -> Vector2:
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return chase
	return block_path_dir(chase, e.global_position, p.global_position, p.velocity, t)
