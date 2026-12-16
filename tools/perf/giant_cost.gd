extends SceneTree
## 거인 셋 그리기 비용 (규칙 12-02 전후 그리기 호출, 12-16 '초대형'): giant_gif.gd와 같은 장면 (영웅 무적, 우두머리 아래 거리 px에 붙여 둠,
## frenzy면 광폭 문턱 아래로 — 모용희 변신)에서 4초 뒤 12초 동안 프레임마다 그리기 호출·도형 수를 잰다.
## godot --path . --resolution 330x587 -s res://tools/perf/giant_cost.gd -- <out(무시)> <우두머리 id> <전장> <영웅> [거리=230] [frenzy]
## 결과 줄: GIANTCOST <우두머리> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> look <그림 배율>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var boss_id: String = a[1]
	var gap := float(a[4]) if a.size() > 4 else 230.0
	var frenzy := a.size() > 5 and a[5] == "frenzy"
	GameSettings.settings_path = OS.get_user_data_dir() + "/giant_cost_%d.cfg" % OS.get_process_id()
	seed(7)
	var main: Node = await ShotStage.open(self, StringName(a[2]), StringName(a[3]))
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load("res://data/enemies/%s.tres" % boss_id) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	var spot := player.global_position
	e.global_position = spot + Vector2(0, -gap)
	var rows: Array = []
	for i in 960:
		await RenderingServer.frame_post_draw
		if is_instance_valid(player) and player.global_position.distance_to(spot) > 60.0 and not player.is_dashing():
			ShotStage.move_hero(main, spot)
		if i == 200 and frenzy and is_instance_valid(e):
			var f := BossFrame.of(e)
			var at := f.frenzy_at if f else 0.5
			e.health.current = int(e.health.max * (at - 0.02))  # 방패벽이 맞기를 먹어 문턱을 늦게 넘던 일 — 바로 넘김
			BossPhases.on_damaged(e)
		if i < 240:
			continue
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var dsum := 0.0
	var psum := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		dsum += r[0]
		psum += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("GIANTCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d look %.2f" % [boss_id, rows.size(), dsum / n, dm, psum / n, pm,
		EnemySprite.look(e) if is_instance_valid(e) else 0.0])
	quit()
