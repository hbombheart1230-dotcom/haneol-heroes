extends GdUnitTestSuite
## 근접 잡몹이 왜 공격을 못 하나 재기 (조사용, feel/melee-ai): 한산 물결을 StageSim으로 돌리며 잡몹(우두머리·정예 아님, 근접 예고)마다
## 예고 시작·타격·끊김·빗맞음·영웅 맞힘을 세고, 대기(READY) 틱을 이유별로 센다. 접촉 피해는 끈다.
## HH_MOVE=1이면 영웅이 가만히 서지 않고 가장 가까운 적 둘레를 돈다 (실제 엄지 조작에 가깝게).

class MeleeProbe extends StageSim:
	var moving := false
	var starts := 0
	var strikes := 0
	var hits := 0
	var cancels := 0
	var enemies_seen := {}
	var enemies_attacked := {}
	var reasons := {}
	var _prev := {}

	func _approach(e: Enemy) -> void:
		if not moving or e == null:
			super(e)
			return
		var to := e.global_position - player.global_position
		var side := to.orthogonal().normalized()
		if to.length() > want * 1.2:
			player.set_move_input(to.normalized())
		else:
			player.set_move_input(side)  # 둘레 돌기
			player.facing = to.normalized()

	func _tick_world(list: Array, res: Dictionary) -> void:
		var hp0 := player.health.current
		var snap := {}
		for e: Enemy in list:
			if _is_grunt(e):
				snap[e] = e.attack.state
				enemies_seen[e.get_instance_id()] = true
				if e.attack.state == EnemyAttack.State.READY:
					_note(e)
		super(list, res)
		var dropped := player.health.current < hp0
		for e in snap:
			if not is_instance_valid(e) or e.attack == null:
				continue
			var was: int = snap[e]
			var now: int = e.attack.state
			if was == EnemyAttack.State.READY and now == EnemyAttack.State.WINDUP:
				starts += 1
				enemies_attacked[e.get_instance_id()] = true
			elif was == EnemyAttack.State.WINDUP and now == EnemyAttack.State.RECOVER:
				strikes += 1
				if dropped:
					hits += 1
			elif was == EnemyAttack.State.WINDUP and now == EnemyAttack.State.READY:
				cancels += 1

	func _is_grunt(e: Enemy) -> bool:
		return is_instance_valid(e) and not e.health.is_dead() and e.attack != null and e.data != null \
			and not e.data.is_boss and not e.data.is_elite and not e.attack.is_shoot()

	## 대기 중인 이 적이 왜 안 치는지 한 가지로 센다.
	func _note(e: Enemy) -> void:
		var a := e.attack
		var d := e.global_position.distance_to(player.global_position)
		var why := "ready_in_range"
		if e.reaction and (e.reaction.is_staggered() or e.reaction.is_down()):
			why = "staggered"
		elif d > 600.0:
			why = "far_over_600"
		elif d > a.data.trigger_range:
			why = "out_of_range_tokenless" if (e.brain and e.brain.melee and not AttackTokens.has(e.brain.id) and d <= e.brain.ai.engage_radius) else "out_of_range_walking"
		elif a._cooldown > 0.0:
			why = "cooldown"
		elif a.hold_left > 0.0:
			why = "hold"
		elif EnemyAttack.active_windups >= EnemyAttack.max_concurrent and not a.data.bypass_cap:
			why = "windup_cap"
		reasons[why] = int(reasons.get(why, 0)) + 1


func _run(seed_v: int, moving: bool, smart: bool, miss: float) -> void:
	var ai: EnemyAIData = Enemy.AI
	var saved := [ai.token_return_level, ai.lead_aim_level, ai.flank_level, ai.max_melee_tokens, ai.hold_radius]
	if not smart:
		ai.max_melee_tokens = 3
		ai.hold_radius = 240.0
		ai.token_return_level = -1
		ai.lead_aim_level = -1
		ai.flank_level = -1
	var st := ResourceLoader.load("res://data/stages/hansan_1592.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var sim := MeleeProbe.new(self)
	sim.contact = false
	sim.moving = moving
	sim.miss_rate = miss
	await sim.setup_stage(st, seed_v)
	var r := sim.run_waves()
	var total := 0
	for k in sim.reasons:
		total += int(sim.reasons[k])
	var pct := {}
	for k in sim.reasons:
		pct[k] = "%.0f%%" % (100.0 * float(sim.reasons[k]) / maxf(total, 1))
	print("[melee-probe] seed %d %s %s miss %.1f: time %.1fs grunts %d attacked %d (%.0f%%) starts %d strikes %d (%.0f%% of starts) hits %d hero_dmg %d | why %s" % [
		seed_v, "MOVING" if moving else "STILL", "NEW" if smart else "OLD", miss, r["time"], sim.enemies_seen.size(), sim.enemies_attacked.size(),
		100.0 * sim.enemies_attacked.size() / maxf(sim.enemies_seen.size(), 1), sim.starts, sim.strikes, 100.0 * sim.strikes / maxf(sim.starts, 1),
		sim.hits, r["damage"], str(pct)])
	sim.free_all()
	BossSim.reset_globals()
	ai.token_return_level = saved[0]
	ai.lead_aim_level = saved[1]
	ai.flank_level = saved[2]
	ai.max_melee_tokens = saved[3]
	ai.hold_radius = saved[4]


func test_ab() -> void:
	for s in [11, 23]:
		for smart in [false, true]:
			await _run(s, false, smart, 0.0)
			await _run(s, false, smart, 0.5)
	for smart in [false, true]:
		await _run(11, true, smart, 0.0)
