extends SceneTree
## 전장 끝에 선 영웅 한 장 (메인 12-08 카메라 HUD 여백·지도 가장자리 한지 번짐): 실제 main에서 영웅을 걸을 수 있는 곳의
## 맨 위(또는 맨 아래) 끝으로 옮기고 카메라가 따라온 뒤 찍는다. 결과 줄에 영웅의 화면 높이·카메라 한계·그리기 호출.
## godot --path . --resolution 720x1280 -s res://tools/shots/edge_shot.gd -- <출력 png> [무대 id] [영웅 id] [top|bottom]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var side: String = a[3] if a.size() > 3 else "top"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1] if a.size() > 1 else "chochungdo")
	GameSettings.hero_id = StringName(a[2] if a.size() > 2 else "shin_saimdang")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	seed(5)
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	sp.set_process(false)
	await _wait(1.0)
	var poly := sp.walk_area
	var best := player.global_position
	for p in poly:  # 걸을 곳의 맨 위(아래) 꼭짓점 쪽, 가운데로 조금 들인 자리
		if (side == "top" and p.y < best.y) or (side == "bottom" and p.y > best.y):
			best = p
	var c := Vector2.ZERO
	for p in poly:
		c += p
	c /= maxf(poly.size(), 1)
	best = best.move_toward(c, 20.0)
	var t := 0.0
	while t < 2.5:
		if main.is_choosing() and main.seal_choice.is_open():  # 판 시작 강화 패가 뜨면 닫는다 (장면만 찍게)
			main.seal_choice.pick(0)
		player.global_position = best
		for e in sp.get_children():
			if e is Enemy:
				e.queue_free()
		await process_frame
		t += 1.0 / 60.0
	await RenderingServer.frame_post_draw
	var cam: Camera2D = Feedback.instance.camera if Feedback.instance else null
	var xf := player.get_viewport().get_canvas_transform()
	var sy := (xf * player.global_position).y
	var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var img := root.get_texture().get_image()
	img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
	img.save_png(out)
	var arena := main.get_node_or_null("Arena") as Arena
	print("[edge-shot] %s %s hero %s screen_y %d limit_top %d limit_bottom %d map %s fringe %s draws %d" % [GameSettings.stage_id, side,
		str(best.round()), roundi(sy), cam.limit_top if cam else 0, cam.limit_bottom if cam else 0,
		str(arena.map.rect) if arena else "-", str(arena.get(&"fringe").visible) if arena and arena.get(&"fringe") else "-", dc])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
