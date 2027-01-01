class_name EnemyTraits
extends RefCounted
## 적 성질 움직임 (EnemyData.traits, 수치는 EnemyTraitData). 순수 함수는 테스트에서 직접 부르고,
## adjust()만 노드(Enemy)를 읽는다. 성질이 없으면 chase를 그대로 돌려준다 (보통 영향 0).


## 흩어짐: cue(영웅 4타 마무리 고리)가 떠 있고 영웅이 trigger_radius 안이면 뒤·옆으로 물러난다.
## dir = 지금 가려던 속도 방향, to_hero = 영웅 쪽 단위 벡터, side = ±1(마리마다 갈라지는 쪽).
static func scatter_dir(dir: Vector2, to_hero: Vector2, dist: float, cue: bool, t: EnemyTraitData, side: float) -> Vector2:
	if not cue or dist > t.trigger_radius or to_hero == Vector2.ZERO:
		return dir
	var away := (-to_hero + to_hero.orthogonal() * side * t.split_side).normalized()
	return dir.lerp(away * maxf(dir.length(), 1.0), t.retreat_mix)


## 에돌기: 영웅이 flank_range보다 멀면 dir을 ±flank_deg 비껴 가고, 가까우면 그대로. side = ±1.
static func flank_dir(dir: Vector2, dist: float, t: EnemyTraitData, side: float) -> Vector2:
	if dist <= t.flank_range or dir == Vector2.ZERO:
		return dir
	return dir.rotated(deg_to_rad(t.flank_deg) * side)


## 방패막이 자리: 아군 ally에서 영웅 쪽으로 gap만큼 앞.
static func shield_goal(ally: Vector2, hero: Vector2, gap: float) -> Vector2:
	var to := hero - ally
	return ally + (to.normalized() * gap if to.length_squared() > 1.0 else Vector2.ZERO)


## 방패 벽: 아군→영웅 줄에 직각으로 slot(-1·0·+1)칸 × spread만큼 옆 자리. spread 0이면 그대로 (한산 방패막이).
static func wall_offset(ally: Vector2, hero: Vector2, spread: float, slot: int) -> Vector2:
	var to := hero - ally
	if spread <= 0.0 or to.length_squared() <= 1.0:
		return Vector2.ZERO
	return to.normalized().orthogonal() * spread * slot


## 방패막이 속도: 자리로 가고, hold_radius 안이면 멈춘다. speed = 걷는 빠르기(px/s).
static func shield_velocity(pos: Vector2, goal: Vector2, speed: float, hold_radius: float) -> Vector2:
	var d := goal - pos
	if d.length() <= hold_radius:
		return Vector2.ZERO
	return d.normalized() * speed


## Enemy가 chase를 정한 뒤 한 번 부른다. 켜진 성질이 없으면 그대로.
static func adjust(e: Enemy, chase: Vector2) -> Vector2:
	if e.data == null:
		return chase
	if ShieldMarch.bound(e):  # 방패 무리: 제 걸음 그대로 (길막기는 무리 안에서)
		return chase
	if BossFallBack.active(e):  # 물러섰다 다시 뛰어듦 (BossFrameCalls)
		return BossFallBack.steer(e, chase)
	if BossReentry.active(e):  # 빠져서 노려보는 중: 선다 (12-23)
		return BossReentry.steer(e, chase)
	var list := active(e)
	if list.is_empty() or e.target == null or not is_instance_valid(e.target):
		return CommanderMoves.tick(e, CommanderBrain.tick(e, chase))  # 적장 머리: 큰 기술 뒤 노리기 (메인 12-10) + 적장 행동 (12-20)
	var out := chase
	for t in list:
		if e.brain and e.brain.on_ring and t.kind in [EnemyTraitData.Kind.FLANK, EnemyTraitData.Kind.SURROUND]:
			continue  # 무리의 자리로 가는 중 (GruntSquads)
		match t.kind:
			EnemyTraitData.Kind.SCATTER:
				if _finisher_cue(e.target):  # 고리가 없으면 scatter_dir은 그대로 돌려준다: 셈하지 않는다
					var to := e.target.global_position - e.global_position
					var side := 1.0 if e._seed_id() % 2 == 0 else -1.0
					out = scatter_dir(out, to.normalized(), to.length(), true, t, side)
			EnemyTraitData.Kind.FLANK:
				var to2 := e.target.global_position - e.global_position
				out = flank_dir(out, to2.length(), t, 1.0 if e._seed_id() % 2 == 0 else -1.0)
			EnemyTraitData.Kind.LATE_STRIKE, EnemyTraitData.Kind.PUNISH_CHARGE, EnemyTraitData.Kind.DASH_END, EnemyTraitData.Kind.GUARD_BREAK:
				GrowthCounters.tick(e, t)  # 영웅 성장에 맞서는 버릇 (움직임은 그대로)
			EnemyTraitData.Kind.SYNC, EnemyTraitData.Kind.KITE, EnemyTraitData.Kind.LEAD_SHOT, EnemyTraitData.Kind.FAN_SHOT:
				SmartMoves.tick(e, t)
			EnemyTraitData.Kind.DASH_PUNISH, EnemyTraitData.Kind.HABIT:
				BossReads.tick(e, t)  # 우두머리 읽는 수 (어려움부터, min_mode)
			EnemyTraitData.Kind.FEINT_LATE, EnemyTraitData.Kind.FEINT_TURN, EnemyTraitData.Kind.ESCORT_PIN, EnemyTraitData.Kind.LOW_HP_PRESS:
				BossHell.tick(e, t)  # 우두머리 지옥 수 (min_mode 2)
			EnemyTraitData.Kind.CHAIN_EXTRA, EnemyTraitData.Kind.MARKS:
				StageKnobs.tick(e, t)
			EnemyTraitData.Kind.BACKSTAB:
				out = ReadMoves.backstab(e, out, t)
			EnemyTraitData.Kind.HAZARD_AVOID:
				out = ReadMoves.avoid(e, out, t)
			EnemyTraitData.Kind.BLOCK_PATH:
				out = ReadMoves.block_path(e, out, t)
			EnemyTraitData.Kind.FAR_RUSH, EnemyTraitData.Kind.FAR_SHIELD, EnemyTraitData.Kind.FAR_DUCK:
				out = FarAnswers.steer(e, out, t)  # 먼 데서 맞음에 답 (세종 전장 12-16)
			EnemyTraitData.Kind.SURROUND:
				out = SmartMoves.surround(e, out, t)
			EnemyTraitData.Kind.SHIELD_FRONT:
				var ally := _aiming_ally(e, t)
				if ally:
					var goal := shield_goal(ally.global_position, e.target.global_position, t.gap)
					goal += wall_offset(ally.global_position, e.target.global_position, t.wall_spread, ReadMoves.wall_slot(e, ally, t) if t.wall_spread > 0.0 else 0)
					out = shield_velocity(e.global_position, goal, e.data.move_speed, t.hold_radius)
	return CommanderMoves.tick(e, CommanderBrain.tick(e, out))


## 켜진 성질 (자료 성질 + 전장 성질): 고르는 조건이 그대로면 적에 담아 둔 목록을 다시 쓴다 (매 물리 틀 새 목록 만들던 것, S20 끊김 12-07).
## 조건 = 자료·두 성질 목록(같은 배열·같은 길이)·난이도·물결·모드. 하나라도 바뀌면 다시 고른다.
static func active(e: Enemy) -> Array[EnemyTraitData]:
	var d := e.data
	var c := e.trait_cache
	if c.size() == 9 and c[0] == d and is_same(c[1], d.traits) and c[2] == d.traits.size() and is_same(c[3], e.stage_traits) \
			and c[4] == e.stage_traits.size() and c[5] == e.difficulty_level and c[6] == e.wave_number and c[7] == e.difficulty_mode:
		return c[8]
	var list := d.active_traits(e.difficulty_level, e.wave_number, e.difficulty_mode)
	if not e.stage_traits.is_empty():
		list.append_array(EnemyData.pick_traits(e.stage_traits, e.difficulty_level, e.wave_number, e.difficulty_mode))
	list.append_array(CommanderBrain.traits_for(e, list))  # 적장: 보통부터 꼴에 맞는 읽기 성질 (메인 12-10)
	e.trait_cache = [d, d.traits, d.traits.size(), e.stage_traits, e.stage_traits.size(), e.difficulty_level, e.wave_number,
		e.difficulty_mode, list]
	return list


## 영웅 발밑에 마무리 고리가 떠 있는지.
static func _finisher_cue(target: Node) -> bool:
	var c := target.get_node_or_null("SkillCaster") as SkillCaster
	return c != null and c.finisher_cue.shown


## 지킬 아군 중 지금 겨누는(예고 중인) 가장 가까운 것.
static func _aiming_ally(e: Enemy, t: EnemyTraitData) -> Enemy:
	var best: Enemy = null
	var best_d := t.ally_radius
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o == e or o.attack == null or o.attack.state != EnemyAttack.State.WINDUP:  # 겨누는 적은 몇 안 된다: 가장 싼 것부터
			continue
		if o.data == null or o.health.is_dead() or not t.ally_ids.has(String(o.data.id)):
			continue
		var d := o.global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = o
	return best
