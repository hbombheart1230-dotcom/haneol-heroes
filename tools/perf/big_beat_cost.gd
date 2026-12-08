extends SceneTree
## 우두머리 큰 박자 그리기 비용 (규칙 12-02: 전후 그리기 호출·도형 수). 그 전장 무대에 우두머리를 세우고 영웅(무적)이
## 300px 둘레를 천천히 돌게 한 뒤 12초 동안 프레임마다 잰다. on = 큰 박자를 곧바로 (시계 1초), off = 큰 박자 없음 (전).
## godot --path . --resolution 330x587 -s res://tools/perf/big_beat_cost.gd -- <out(무시)> <stage> <hero> <boss tres 이름> <on|off|lines1>
## 결과 줄: BBCOST <우두머리> <on|off|lines1> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> beats <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[1] if a.size() > 1 else "myeongnyang_1597")
	var hero := StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	var boss := a[3] if a.size() > 3 else "myeongnyang_kurushima"
	var mode := a[4] if a.size() > 4 else "on"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var d := ResourceLoader.load("res://data/enemies/%s.tres" % boss, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	if mode == "off" or mode == "lines1":
		d.boss_feel.big_beat = null
	if mode == "lines1":  # 체력 줄 눈금 없이 (HUD 그리기 비교)
		d.boss_feel.hp_lines = 1
	elif d.boss_feel.big_beat:
		d.boss_feel.big_beat.first = 1.0
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var rows: Array = []
	for i in 960:
		await RenderingServer.frame_post_draw
		var t := i / 60.0
		if is_instance_valid(e):
			player.global_position = e.global_position + Vector2.from_angle(t * 0.6) * 300.0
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
	var beats := int(e.get_meta(BossBigBeat.COUNT, 0)) if is_instance_valid(e) else -1
	print("BBCOST %s %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d beats %d" % [boss, mode, rows.size(), dsum / n, dm, psum / n, pm, beats])
	quit()
