extends SceneTree
## 와키자카 A (메인 12-13: 무력화 막대·깃발 알림·막힘 먹 튐) 그리기 비용: 같은 장면에서 두 마디를 잰다.
##   check: 필살 앞 기 모으기(BossBreakCheck.start)부터 frames 프레임 — 그동안 20프레임마다 맞음 (막대가 깎임).
##   flag : 군기를 세운 순간(EnemyActions.plant)부터 frames 프레임 — 그동안 20프레임마다 우두머리를 침 ('막힘').
## (12-14부터 와키자카는 늘 '아주 빠름' — HH_WAKI_MODE는 없어졌다.) int에도 있는 API만 (전후를 같은 도구로).
## HH_WAKI_MODE=now godot --path . --resolution 720x1280 -s res://tools/perf/waki_a_cost.gd -- [무대] [영웅] [frames] [out 폴더]
## 결과 줄: WAKIACOST check|flag frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "hansan_1592")
	var hero := StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	var n := int(a[2]) if a.size() > 2 else 180
	var out := a[3] if a.size() > 3 else ""
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = Vector2(0, -130)
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = Vector2(0, 130)
	for i in 600:  # 우두머리 소개 카드가 다 걷힐 때까지
		await process_frame
		hold.call()
	BossBreakCheck.start(e, "칼을 받아라!")
	await _measure("check", n, e, hold, out)
	BossBreakCheck.cancel(e)
	for i in 60:
		await process_frame
		hold.call()
	var plant: EnemyAttackData = null
	var pools: Array = [e.data.patterns]
	for ph in e.data.phases:
		pools.append((ph as BossPhaseData).patterns)  # 군기는 단계 공격 묶음에 있다
	for pool in pools:
		for p in pool:
			if p and (p as EnemyAttackData).spawn_on_strike:
				plant = p
	if plant and e.attack:
		e.attack.aim_dir = Vector2.DOWN
		e.attack.target_point = Vector2(160, 0)
		EnemyActions.plant(e, plant)
	print("WAKIA plant %s guarded %s" % [plant != null, BossFrame.guarded(e)])
	await _measure("flag", n, e, hold, out)
	quit()


func _measure(tag: String, n: int, e: Enemy, hold: Callable, out: String) -> void:
	var sum_d := 0.0
	var sum_p := 0.0
	var max_d := 0
	var max_p := 0
	for i in n:
		if i % 20 == 5 and is_instance_valid(e):
			e.health.damage(6)
		await process_frame
		hold.call()
		if out != "" and i == 30:
			root.get_viewport().get_texture().get_image().save_png(out.path_join("waki_a_%s.png" % tag))
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		sum_d += d
		sum_p += p
		max_d = maxi(max_d, d)
		max_p = maxi(max_p, p)
	print("WAKIACOST %s frames %d draws_avg %.1f draws_max %d prims_avg %d prims_max %d" % [tag, n, sum_d / n, max_d, roundi(sum_p / n), max_p])
