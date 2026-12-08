extends SceneTree
## 적 탄 보이기 그림 비용·모습 (규칙 12-02 그리기 호출 전후): 한산에 조총 탄 8발을 멈춰 두고 포격선 예고 끝(포탄이 날아오는 중)을 세운 채
## 30프레임 잰다. mode on = 지금 (ShotTrailData 켬, 포탄 그림), off = 예전 (층 없음, 탄 z 그대로, 포탄 없음). 마지막 프레임을 그림으로.
## godot --path . --resolution 720x1280 -s res://tools/perf/shot_trail_cost.gd -- <out 폴더> <on|off>
## 결과 줄: SHOTCOST <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const MUSKET := preload("res://data/enemies/look/musket_ball.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://"
	var on := (a[1] if a.size() > 1 else "on") == "on"
	ShotTrailData.default().enabled = on
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.active = false
	var c := player.global_position
	for i in 8:
		var s := EnemyArrow.new()
		s.look = MUSKET if i % 2 == 0 else null  # 조총 넷·화살 넷
		s.direction = Vector2.RIGHT.rotated(TAU * i / 8.0)
		s.global_position = c - s.direction * 170.0
		s.traveled = 120.0
		s.set_physics_process(false)
		sp.add_child(s)
	var hz := _hazards(main)
	var lane: LaneStrike = hz.get_child(0) as LaneStrike if hz and hz.get_child_count() > 0 else null
	if lane:
		lane.set_physics_process(false)
		lane.row = 0
		for i in lane.data.rows.size():  # 영웅에 가장 가까운 줄 (그림에 포탄이 보이게)
			if absf(lane.data.rows[i].x - c.y) < absf(lane.data.rows[lane.row].x - c.y):
				lane.row = i
		if not on:
			lane.data = lane.data.duplicate()
			lane.data.lob = null
		lane.clock.warn = 0.35  # 포탄이 반쯤 날아온 때
		lane.queue_redraw()
		lane.rim.queue_redraw()
	var rows: Array = []
	for i in 30:
		await RenderingServer.frame_post_draw
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	root.get_viewport().get_texture().get_image().save_png(out.path_join("shot_trail_%s.png" % ("on" if on else "off")))
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	print("SHOTCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d lane %s" % ["on" if on else "off", rows.size(), d / 30.0, dm, p / 30.0, pm, str(lane != null)])
	quit()


func _hazards(n: Node) -> StageHazards:
	if n is StageHazards:
		return n
	for c in n.get_children():
		var h := _hazards(c)
		if h:
			return h
	return null
