class_name SmartMoves
extends RefCounted
## 어려움·지옥 손잡이 셋 (EnemyTraitData SYNC·KITE·SURROUND, build/plan/hard_hell_plan.md 1장). EnemyTraits.adjust가 공격 중이 아닐 때 부른다.
## 수치는 그대로 — 언제 겨누고 어디로 걷는지만. 켬은 성질 데이터(min_level·hell_only)로, 붙이지 않으면 꺼짐 (기본).

## 에워싸기: 제 칸에 이만큼(px) 다가가면 닿은 것으로.
const SLOT_REACHED := 40.0


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := e.target as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	match t.kind:
		EnemyTraitData.Kind.KITE:
			e.attack.kite_extra = t.kite
		EnemyTraitData.Kind.SYNC:
			if not can_sync(e.attack, e.global_position.distance_to(p.global_position)):
				return
			for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
				var o := n as Enemy
				if o == null or o == e or o.attack == null or o.data == null or not o.data.traits.has(t):
					continue
				if o.global_position.distance_to(e.global_position) <= t.sync_radius and just_started(o.attack, t.sync_window):
					if e.attack.begin_windup(e.global_position, p):
						EnemyActions.on_windup(e)  # 예고 소리 (tick 밖에서 시작)
					return


## 맞춰 덤비기를 걸 수 있는지: 쉬는 중이 아님, 사거리 안, 동시 예고 상한 아래 (읽힘 지킴이).
static func can_sync(a: EnemyAttack, dist: float) -> bool:
	return a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and not a.is_shoot() \
		and dist <= a.data.trigger_range and EnemyAttack.active_windups < EnemyAttack.max_concurrent


## 상대가 겨누기 시작한 지 window초 안인지.
static func just_started(a: EnemyAttack, window: float) -> bool:
	return a.state == EnemyAttack.State.WINDUP and a.windup_ratio() * maxf(a.data.windup, 0.01) <= window


## 에워싸기: 제 칸 자리(영웅 둘레 slots칸 가운데 씨앗 몫, 반지름 radius)에 닿을 때까지 그리로 향한다. 칸에 닿았거나
## 영웅에 바짝(반지름의 절반 안) 붙었으면 그대로 쫓는다.
static func surround(e: Enemy, chase: Vector2, t: EnemyTraitData) -> Vector2:
	if e.target == null or not is_instance_valid(e.target):
		return chase
	return surround_dir(e.global_position, e.target.global_position, e._seed_id(), t.surround_slots, t.surround_radius, chase)


static func surround_dir(pos: Vector2, hero: Vector2, seed_id: int, slots: int, radius: float, chase: Vector2) -> Vector2:
	if slots <= 0 or pos.distance_to(hero) <= radius * 0.5 or chase == Vector2.ZERO:
		return chase
	var goal := hero + Vector2.from_angle(TAU * float(posmod(seed_id, slots)) / float(slots)) * radius
	if pos.distance_to(goal) <= SLOT_REACHED:
		return chase
	return (goal - pos).normalized() * chase.length()
