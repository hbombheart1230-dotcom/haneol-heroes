extends SceneTree
## 보스 예고 그림 비용 (규칙 12-02: 붓 그림으로 바꾼 뒤 같은 장면 전후 그리기 호출·도형 수): 우두머리에게 예고 하나를 시켜
## 예고 동안 프레임마다 재어 평균·최대를 낸다. 초충도 = 땅굴 솟기 그림자 (EnemyLeap), 경복궁 = 막아 두기 벽 자리 그림자 (PathWallTell).
## godot --path . --resolution 720x1280 -s res://tools/perf/boss_tell_cost.gd -- <out 폴더(무시)> <chochungdo|gyeongbokgung_1433>
## 결과 줄: TELLCOST <무대> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[1] if a.size() > 1 else "chochungdo")
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, &"shin_saimdang" if stage == &"chochungdo" else &"sejong")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for i in 200:
		await process_frame
		if is_instance_valid(e):
			e.global_position = Vector2(-100, -260)
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = Vector2(120, 200)
	var pick: EnemyAttackData = null
	for p: EnemyAttackData in e.attack.patterns:
		if (stage == &"chochungdo" and p.leap) or (stage != &"chochungdo" and p.kind == EnemyAttackData.Kind.CHARGE and p.path_walls):
			pick = p
			break
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	var rows: Array = []
	while is_instance_valid(e) and e.attack.state == EnemyAttack.State.WINDUP and rows.size() < 400:
		await RenderingServer.frame_post_draw
		player.global_position = Vector2(120, 200)
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("TELLCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [stage, rows.size(), d / n, dm, p / n, pm])
	quit()
