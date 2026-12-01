extends GdUnitTestSuite
## 탐침 (통합에 넘기지 않음): test_boss_chase_report 'boss_general never closed in' — 긴 내닫기 켬/끔으로 몸풀기 뒤 우두머리 상태.

const YI := "res://data/heroes/yi_sun_sin.tres"


func after_test() -> void:
	WalkChargeData.get_default().enabled = true
	BossSim.reset_globals()


func test_probe() -> void:
	for walk_on in [true, false]:
		WalkChargeData.get_default().enabled = walk_on
		var d := ResourceLoader.load("res://data/enemies/boss_general.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
		ChaseSwitch.set_old(d, false, false)
		var sim := BossSim.new(self)
		sim.use_hero(YI, 90.0, 170.0)
		await sim.setup(d, 11)
		var w: WalkCharge = sim.caster.dash_auto.walk
		var longs := [0]
		w.long_started.connect(func(_a: Vector2, _b: Vector2) -> void: longs[0] += 1)
		sim.run(BossSim.Bot.DODGE, 6.0)
		print("[probe] walk_on=%s after warmup: longs %d stacks %d hp %d boss_hp %d boss_pos %s hero_pos %s atk_state %s stun %.2f" % [walk_on, longs[0], w.stacks, sim.player.health.current, sim.boss.health.current, sim.boss.global_position.round(), sim.player.global_position.round(), sim.boss.attack.state if sim.boss.attack else -1, sim.boss._stun_left])
		sim.player.global_position = sim.boss.global_position + Vector2(0, 1000)
		if sim.boss.attack:
			sim.boss.attack.cancel()
		sim.player.set_move_input(Vector2.ZERO)
		var t := 0.0
		while t < 10.0 and is_instance_valid(sim.boss):
			sim.run(BossSim.Bot.IDLE, 0.5)
			t += 0.5
			var cd: BossChaseDash = sim.boss.get_meta(BossChaseDash.META) if sim.boss.has_meta(BossChaseDash.META) else null
			print("[probe]  t=%.1f dist %.0f boss_pos %s atk %s data %s chase %s dashes %d stun %.2f freeze %.2f slow %.2f vel %s" % [t, sim.player.global_position.distance_to(sim.boss.global_position), sim.boss.global_position.round(), sim.boss.attack.state if sim.boss.attack else -1, sim.boss.attack.data.resource_scene_unique_id if sim.boss.attack and sim.boss.attack.data else "-", cd.state if cd else -1, cd.dashes if cd else -1, sim.boss._stun_left, sim.boss._freeze_left, sim.boss._slow_factor, sim.boss.velocity.round()])
			if sim.player.global_position.distance_to(sim.boss.global_position) <= 260.0:
				break
		sim.free_all()
