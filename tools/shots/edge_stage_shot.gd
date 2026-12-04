extends SceneTree
## 가장자리 둑·앞 가림 전장별 정지 그림 + 그리기 호출 (2026-12-04, 1장 네 전장): 첫 구역에서 영웅을 (x, y)에 세우고
## 90틀 동안 그리기 호출 평균·최대를 찍은 뒤 한 장 저장. 새 기능을 직접 부르지 않아 전·후 가지에서 같은 스크립트로 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/edge_stage_shot.gd -- <무대 id> <x> <y> <출력 png> [구역 번호]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"sejong"
	GameSettings.stage_id = StringName(args[0])
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if not stages.any(func(s: StageTheme) -> bool: return s.id == StringName(args[0])):  # 2·3장은 아직 main 무대 목록 밖
		stages.append(load("res://data/stages/%s.tres" % args[0]) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var hp := player.get_node("Health")
	for i in 200:  # 처음부터 적을 치우고 체력을 채운다 (첫 물결에 쓰러지면 쓰러짐 화면이 덮는다)
		await process_frame
		hp.max = 99999
		_calm(spawner, hp)
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	spawner.active = false
	player.grant_invulnerability(9999.0)
	if args.size() > 4:  # 다른 구역 겉모습으로 (배경·소품·막는 것·둑·가림)
		var st := load("res://data/stages/%s.tres" % args[0]) as StageTheme
		ZoneLook.apply(main.get_node("Arena") as Arena, st.zones[int(args[4])], st)
	player.global_position = Vector2(float(args[1]), float(args[2]))
	for i in 30:
		await process_frame
		_calm(spawner, hp)
	var dc: Array[int] = []
	for i in 90:
		await process_frame
		_calm(spawner, hp)
		dc.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var sum := 0
	for v in dc:
		sum += v
	print("[edge-stage] %s at %s draw_calls avg %.1f max %d" % [args[0], player.global_position, float(sum) / dc.size(), dc.max()])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[3])
	quit()


## 적을 치우고 체력을 채운다 (쓰러짐 화면이 그림·그리기 호출을 덮지 않게).
func _calm(spawner: Node, hp: Node) -> void:
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	hp.current = 99999
