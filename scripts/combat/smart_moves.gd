class_name SmartMoves
extends RefCounted
## 어려움·지옥 손잡이 (EnemyTraitData SYNC·KITE·SURROUND·LEAD_SHOT·FAN_SHOT, build/plan/hard_hell_plan.md 1장). EnemyTraits.adjust가 공격 중이 아닐 때 부른다.
## 수치는 그대로 — 언제 겨누고 어디로 걷는지만. 켬은 성질 데이터(min_level·min_mode)로, 붙이지 않으면 꺼짐 (기본).

## 에워싸기: 제 칸 방향에서 이만큼(도) 안이면 제 쪽에 온 것으로.
const SLOT_ARC := 25.0


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	match t.kind:
		EnemyTraitData.Kind.KITE:
			e.attack.kite_extra = t.kite if e.attack.is_shoot() else 0.0
		EnemyTraitData.Kind.LEAD_SHOT:  # 가(바닥 예고 없음)에서도 켬: 사격 예고 줄은 가에서도 보인다 (keep_shoot, 검토 12-03)
			e.attack.shot_lead_k = t.shot_lead_k
			e.attack.shot_lead_max = t.shot_lead_max
		EnemyTraitData.Kind.FAN_SHOT:
			e.attack.fan_count = t.fan_count
			e.attack.fan_deg = t.fan_deg
		EnemyTraitData.Kind.SYNC:
			var a := e.attack
			if e.formation or not can_sync(a, e.global_position.distance_to(p.global_position)):
				return  # 대형은 줄 규칙대로
			TellTurn.joining = true  # 맞춰 덤비기는 협공
			var open := EnemyAttackPhase.gates_open(a, e.global_position)
			TellTurn.joining = false
			if not open:
				return  # 시작 문은 평소와 같은 한 곳 (예고 상한·박자·큰 한 방 미루기, 12-20)
			for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
				var o := n as Enemy
				if o == null or o == e or o.attack == null or o.data == null or not o.data.traits.has(t):
					continue
				if o.global_position.distance_to(e.global_position) <= t.sync_radius and just_started(o.attack, t.sync_window):
					if e.attack.begin_windup(e.global_position, p):
						EnemyActions.on_windup(e)  # 예고 소리 (tick 밖에서 시작)
					return


## 앞질러 쏘기 자리 보정: 영웅 속도 × (예고 + 날아갈 시간) × k, 최대 max_px. speed 0이면 날아갈 시간은 0.
## err_deg: 적장 겨눔 오차 (사람 한계 ±20°, CommanderBrain.LEAD_ERR) — 앞지른 몫만 돌린다.
static func shot_lead(vel: Vector2, windup: float, dist: float, speed: float, k: float, max_px: float, err_deg: float = 0.0) -> Vector2:
	var fly := dist / speed if speed > 0.0 else 0.0
	return (vel * (windup + fly) * k).limit_length(max_px).rotated(deg_to_rad(err_deg))


## 사격 방향들: 부채 화살이 켜졌고 이어 쏘기 마지막 발(뒤에 사격이 없음 — 성질이 사격 아닌 꼬리를 달아도)이면 aim에서 ±deg로 count발, 아니면 aim 하나.
static func shot_dirs(a: EnemyAttack) -> Array[Vector2]:
	var out: Array[Vector2] = [a.aim_dir]
	if a.data and a.data.shot_count > 1 and a.is_shoot():  # 데이터로 정한 여러 발 (우두머리): 이어 쏘기여도 늘 부채
		out.clear()
		var half := a.data.shot_spread * (a.data.shot_count - 1) * 0.5
		for i in a.data.shot_count:
			out.append(a.aim_dir.rotated(deg_to_rad(lerpf(-half, half, float(i) / float(a.data.shot_count - 1)))))
		return out
	if a.data and a.data.has_meta(BossEscort.MINE):
		return out  # 호위가 끼어드는 한 발은 부채가 아니다 (피하는 쪽이 한 줄 기준)
	var nxt := a.data.follow_up if a.data else null
	if a.fan_count <= 1 or not a.is_shoot() or (nxt != null and nxt.kind == EnemyAttackData.Kind.SHOOT):
		return out
	out.clear()
	for i in a.fan_count:
		out.append(a.aim_dir.rotated(deg_to_rad(lerpf(-a.fan_deg, a.fan_deg, float(i) / float(a.fan_count - 1)))))
	return out


## 맞춰 덤비기를 걸 수 있는지: 쉬는 중이 아님, 사거리 안, 동시 예고 상한 아래 (읽힘 지킴이).
static func can_sync(a: EnemyAttack, dist: float) -> bool:
	return a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and not a.is_shoot() \
		and dist <= a.data.trigger_range and EnemyAttack.active_windups + WindupReserve.slots() < EnemyAttack.max_concurrent and EnemyLeap.can_start(a.data)


## 상대가 겨누기 시작한 지 window초 안인지.
static func just_started(a: EnemyAttack, window: float) -> bool:
	return a.state == EnemyAttack.State.WINDUP and a.windup_ratio() * maxf(a.data.windup, 0.01) <= window


## 에워싸기: 영웅 둘레를 slots칸으로 나눠 제 칸(씨앗 몫) 쪽에 있으면 평소대로 쫓고(공격권·거리 유지·밀어내기 그대로),
## 아니면 고리 밖에선 제 칸 자리로, 고리 안에선 영웅 둘레를 돌아 제 칸 쪽으로 간다. 칸 경계 SLOT_ARC도로 흔들리지 않게.
static func surround(e: Enemy, chase: Vector2, t: EnemyTraitData) -> Vector2:
	if e.target == null or not is_instance_valid(e.target):
		return chase
	return surround_dir(e.global_position, e.target.global_position, e._seed_id(), t.surround_slots, t.surround_radius, chase)


static func surround_dir(pos: Vector2, hero: Vector2, seed_id: int, slots: int, radius: float, chase: Vector2) -> Vector2:
	if slots <= 0 or chase == Vector2.ZERO or pos.distance_to(hero) < 1.0:
		return chase
	var slot_ang := TAU * float(posmod(seed_id, slots)) / float(slots)
	var diff := wrapf(slot_ang - (pos - hero).angle(), -PI, PI)
	if absf(diff) <= deg_to_rad(SLOT_ARC):
		return chase
	var dir: Vector2
	if pos.distance_to(hero) > radius:
		dir = (hero + Vector2.from_angle(slot_ang) * radius - pos).normalized()
	else:
		dir = -(pos - hero).normalized().orthogonal() * signf(diff)  # 둘레를 돈다 (제 칸 쪽으로: 각이 느는 쪽 = -orthogonal)
	return dir * chase.length()
