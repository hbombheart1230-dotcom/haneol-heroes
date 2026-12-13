extends GdUnitTestSuite
## 임시 탐침 (fix/sejong-boss-stall-1213, 합치기 전 지움): 세종 vs 4군 6진 추장 씨앗 11에서 18초 안 치는 구간에 보스가 무엇을 하는지 0.5초마다 찍는다.

const BAL := preload("res://tests/test_boss_balance_sim.gd")
const BOSS := "res://data/enemies/four_garrisons_chief.tres"
const STAGE := "gyeongbokgung_1433"


class Probe extends BossSim:
	var _next := 0.0

	func _tick_extra(res: Dictionary) -> void:
		super._tick_extra(res)
		if _t < _next:
			return
		_next = _t + 0.5
		var b := boss
		var line := "[stall-probe] t=%.1f hero=%s hp=%d dash=%s" % [_t, player.global_position.round(), player.health.current, player.is_dashing()]
		if is_instance_valid(b):
			var a := b.attack
			line += " boss=%s d=%.0f hp=%d/%d ph=%d stun=%s inv=%.2f" % [b.global_position.round(), b.global_position.distance_to(player.global_position), b.health.current, b.health.max, b.phase_index, b.is_stunned(), b.phase_invuln]
			if a:
				line += " st=%d kind=%s cd=%.2f ss=%.2f hold=%.2f trig=%.0f" % [a.state, a.data.kind if a.data else -1, a.cooldown_left(), a.since_strike(), a.hold_left, a.data.trigger_range if a.data else -1.0]
			var br := b.brain
			line += " vel=%s chase=%s dash=%s step=%s form=%s pref=%.0f" % [b.velocity.round(), EnemySteer.chase(b, enemies()).round(), BossChaseDash.velocity_of(b), BossFrameStep.velocity_of(b), b.formation != null, b.data.preferred_range]
			if br:
				line += " brain(melee=%s sweep=%.2f spk=%.2f ready_in=%.2f outside=%.0f band=%.0f)" % [br.melee, br.sweep_left, br.speed_k, br.ready_in, EnemySteer.outside_reach(b), Enemy.AI.stand_off_band]
			line += " phys=%s spd=%.2f" % [b.is_physics_processing(), b.speed_scale()]
		line += " aim=%s group=%d mins=%d wnd=%d" % [aim.name if is_instance_valid(aim) else "-", group.size(), enemies().size(), EnemyAttack.active_windups]
		print(line)


func after_test() -> void:
	BossSim.reset_globals()


func test_probe_sejong_four_seed_11() -> void:
	var hero := "sejong"
	var c: Array = BAL.HEROES[hero]
	var s := 11
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.BOSS, STAGE)
	var sim := Probe.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
	sim.hero_override = grown[0]
	sim.set("start_hp_ratio", grown[2])
	sim.call(&"on_stage", STAGE, grown[0])
	await sim.setup(BAL.boss_for(BOSS, grown[0]), s)
	sim.miss_rate = 0.0
	var r := sim.run(BossSim.Bot.DODGE, 200.0)
	sim.free_all()
	print("[stall-probe] done won=%s time=%s gaps_free=%s windups=%s" % [r["won"], r["time"], r["gaps_free"], r["windups"]])
	assert_bool(true).is_true()
