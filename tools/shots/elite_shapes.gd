extends SceneTree
## 기본 도형으로 보인 셋 (메인 12-07, 그림 검사 'frames_push'): 한산에서 한 장면에 — 포격선 예고 띠(영웅 줄), 왜군 정예 내려찍기
## 예고 고리(영웅 발밑, 속심 = 흰 타원)와 떨어지는 무게추. 붓 그림 바꾸기 전후 같은 장면 비교용.
## godot --path . --resolution 720x1280 -s res://tools/shots/elite_shapes.gd -- <out 폴더>
## 나오는 것: shapes_all.png (전체), shapes_zoom.png (영웅 둘레 2배), 그리기 수 한 줄 [shapes-draws].

const ELITE := "res://data/enemies/waegun_elite.tres"
const DIST := 110.0
const AT := 0.9  # 내려찍기 예고 진행 (추가 내려오는 중)

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	await _wait(6.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_nodes_in_group(Enemy.GROUP):
		(n as Node).queue_free()
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var lanes := main.find_children("*", "LaneStrike", true, false)
	var lane: LaneStrike = lanes[0] if not lanes.is_empty() else null
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	if lane:  # 영웅을 줄 하나 가운데에
		var best := 0
		for i in lane.data.rows.size():
			if absf(lane.data.rows[i].x - spot.y) < absf(lane.data.rows[best].x - spot.y):
				best = i
		spot.y = lane.data.rows[best].x
		lane.row = best
		lane.set_physics_process(false)
	ShotStage.move_hero(main, spot)
	await _wait(0.3)
	var d := load(ELITE) as EnemyData
	var e := sp.spawn_at(d, spot + Vector2(-DIST, -20))
	e.health.max = 99999
	e.health.current = 99999
	var slam: EnemyAttackData = null
	for p in d.patterns:
		if (p as EnemyAttackData).drop_weight != null:
			slam = (p as EnemyAttackData).duplicate()
	slam.follow_up = null
	e.attack.set_patterns([slam])
	e.attack.hold_left = 0.0
	var e_at := e.global_position
	var t := 0.0
	while t < 8.0 and not (e.attack.state == EnemyAttack.State.WINDUP and e.attack.data == slam):
		e.global_position = e_at
		player.global_position = spot
		await process_frame
		t += 1.0 / 60.0
	var total := maxf(e.attack._windup_total, 0.1)
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < total * AT:
		e.global_position = e_at
		player.global_position = spot
		if lane:
			lane.clock.warn = lane.data.warn_time * 0.45  # 예고 반쯤 (양 끝에서 차오르는 중)
			lane.queue_redraw()
			lane.rim.queue_redraw()
		await process_frame
	paused = true
	var draws := 0
	for i in 20:
		await RenderingServer.frame_post_draw
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("[shapes-draws] lane %s draws_avg %.1f" % [lane != null, draws / 20.0])
	var img := root.get_texture().get_image()
	img.save_png(out.path_join("shapes_all.png"))
	var c := main.get_viewport().get_canvas_transform() * ((spot + e_at) * 0.5)
	var r := Rect2i(Vector2i(c) - Vector2i(220, 260), Vector2i(440, 400)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var z := img.get_region(r)
	z.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_LANCZOS)
	z.save_png(out.path_join("shapes_zoom.png"))
	quit()


func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame
