extends SceneTree
## 세운 깃발 그림 비용 (규칙 12-02 그리기 호출 전후, 와키 군기 F1 12-15): 한산에 왜군 군기 둘을 영웅 곁에 세우고
## mode on = FlagArtData (우두머리 깃발처럼), off = 예전 한지빛 노보리 (flag_art 없음). 30프레임 재고 끝 프레임을 <out>/flag_<mode>.png로.
## godot --path . --resolution 720x1280 -s res://tools/perf/flag_cost.gd -- <out 폴더> <on|off>
## 결과 줄: FLAGCOST <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n>

const FLAG := preload("res://data/enemies/waegun_flag.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://"
	var mode := a[1] if a.size() > 1 else "on"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	var d := FLAG.duplicate() as EnemyData
	d.aura = FLAG.aura.duplicate() as EnemyAuraData
	if mode != "on":
		d.aura.flag_art = null
	sp.spawn_at(d, player.global_position + Vector2(-40, -20))  # 영웅과 겹치는 자리
	sp.spawn_at(d, player.global_position + Vector2(160, -220))  # 떨어진 자리
	for i in 10:
		await process_frame
	var rows: Array = []
	for i in 30:
		await RenderingServer.frame_post_draw
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	root.get_viewport().get_texture().get_image().save_png(out.path_join("flag_%s.png" % mode))
	var dsum := 0.0
	var psum := 0.0
	var dm := 0
	for r in rows:
		dsum += r[0]
		psum += r[1]
		dm = maxi(dm, r[0])
	print("FLAGCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f" % [mode, rows.size(), dsum / 30.0, dm, psum / 30.0])
	quit()
