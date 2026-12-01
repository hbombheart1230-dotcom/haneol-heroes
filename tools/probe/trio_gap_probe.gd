extends SceneTree
## 탐침 (읽기만, 2026-12-01): 한산 셋 싸움에서 이끄는 중간 우두머리가 오래 안 치는 동안 무엇에 막혔는지 센다.
## 공격 준비(READY)인데 안 시작한 프레임마다 까닭: 쿨다운·붙잡음(hold)·거리 밖·동시 예고 상한·북 박자·기절·멈춤.
## 쓰기: godot --headless -s res://tools/probe/trio_gap_probe.gd (HH_ONLY_HERO=gwanggaeto 로 영웅 하나).


class Probe extends BossSim:
	var why := {}
	var last_strike := -1.0
	var gap_why := {}
	var worst := {"gap": 0.0, "why": {}}

	func _tick_extra(_res: Dictionary) -> void:
		if not is_instance_valid(boss) or boss.attack == null:
			return
		var a := boss.attack
		var k := ""
		if boss.is_stunned():
			k = "stunned"
		elif boss.is_frozen():
			k = "frozen"
		elif a.state == EnemyAttack.State.WINDUP:
			k = "windup"
		elif a.state == EnemyAttack.State.RECOVER:
			k = "recover"
		elif a.cooldown_left() > 0.0:
			k = "cooldown" if a.hold_left <= 0.0 else "hold"
		elif player and boss.global_position.distance_to(player.global_position) > a.data.trigger_range:
			k = "out_of_range"
		elif not a.data.bypass_cap and EnemyAttack.active_windups >= EnemyAttack.max_concurrent:
			k = "cap"
		elif a.beat_hold.is_valid() and bool(a.beat_hold.call()):
			k = "beat_hold"
		elif a.start_check.is_valid() and not bool(a.start_check.call(boss.global_position)):
			k = "start_check"
		else:
			k = "ready_other"
		gap_why[k] = float(gap_why.get(k, 0.0)) + DT
		if _res["strikes"].size() > int(why.get("_n", 0)):
			why["_n"] = _res["strikes"].size()
			var g: float = 0.0 if last_strike < 0.0 else _clock_now() - last_strike
			if g > float(worst["gap"]):
				worst = {"gap": g, "why": gap_why.duplicate()}
			last_strike = _clock_now()
			gap_why = {}

	func _clock_now() -> float:
		return EnemyAttack.now_sec()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var suite := Node.new()
	root.add_child(suite)
	var heroes := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
	if OS.get_environment("HH_ONLY_HERO") != "":
		heroes = [OS.get_environment("HH_ONLY_HERO")]
	var reach := {"yi_sun_sin": [90.0, 170.0], "gwanggaeto": [110.0, 200.0], "sejong": [280.0, 520.0], "shin_saimdang": [150.0, 240.0]}
	var group: Array = ((load("res://data/stages/hansan_1592.tres") as StageTheme).waves.waves[2] as WaveData).elite_group
	for hero in heroes:
		BossSim.reset_globals()
		var grown: Array = await GrownHeroes.take(suite, hero, 11, GrownHeroes.At.MID, "hansan_1592")
		var h: HeroData = grown[0]
		var sim := Probe.new(suite)
		sim.use_hero("res://data/heroes/%s.tres" % hero, reach[hero][0], reach[hero][1])
		sim.hero_override = h
		var scaled: Array = group.map(func(d: EnemyData) -> EnemyData: return BossHpScale.for_hero(ChaseSwitch.patch(ResourceLoader.load(d.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData), h))
		await sim.setup(scaled[0], 11)
		for i in range(1, scaled.size()):
			sim.group.append(sim.spawner.spawn_elite(Vector2(-220 + 440 * (i - 1), -300), scaled[i]))
		var r := sim.run(BossSim.Bot.DODGE, 120.0)
		var parts: Array = []
		for k in sim.worst["why"]:
			parts.append("%s %.1fs" % [k, sim.worst["why"][k]])
		print("[trio-gap] %s t=%.0fs won=%s gaps %s | longest %.1fs: %s" % [hero, r["time"], r["won"], str(r["gaps"].slice(0, 16)), sim.worst["gap"], ", ".join(parts)])
		sim.free_all()
	quit(0)
