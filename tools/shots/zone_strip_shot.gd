extends SceneTree
## 전장 구역 색 띠 (2026-12-07 오죽헌·묵포도 먹빛 겹침 보기): 전장마다 구역 1·2·3을 게임 그대로(구역 겉모습 ZoneLook·바닥·둑·소품)
## 적 없이 띄워 가운데를 잘라 한 줄로, 전장마다 줄을 아래로 쌓아 한 장. 구역마다 90틀 그리기 호출 평균·최대도 찍는다 (전·후 가지 같은 스크립트).
## godot --path . --resolution 540x960 -s res://tools/shots/zone_strip_shot.gd -- <출력 png> <무대 id>...
## 결과 줄: ZONESTRIP <무대> z<n> draws_avg <n> draws_max <n>

const CROP := Vector2i(300, 420)  # 화면 가운데에서 자르는 크기 (540×960 기준)
const GAP := 8


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var rows: Array = []  # 전장마다 [구역 그림...]
	for k in range(1, args.size()):
		rows.append(await _stage(StringName(args[k])))
	var cols := 0
	for r: Array in rows:
		cols = maxi(cols, r.size())
	var sheet := Image.create_empty(cols * (CROP.x + GAP) + GAP, rows.size() * (CROP.y + GAP) + GAP, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for ri in rows.size():
		for ci in (rows[ri] as Array).size():
			sheet.blit_rect(rows[ri][ci], Rect2i(Vector2i.ZERO, CROP), Vector2i(GAP + ci * (CROP.x + GAP), GAP + ri * (CROP.y + GAP)))
	sheet.save_png(out)
	quit()


func _stage(id: StringName) -> Array:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(id, &"shin_saimdang")
	GameSettings.want_stage_list = false
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var hp := player.get_node("Health")
	for i in 120:
		await process_frame
		_calm(spawner, hp)
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	spawner.active = false
	player.grant_invulnerability(9999.0)
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	var shots: Array = []
	for zi in st.zones.size():
		ZoneLook.apply(main.get_node("Arena") as Arena, st.zones[zi], st)
		var z: ZoneData = st.zones[zi]
		ShotStage.move_hero(main, Vector2(0.0, z.entry.y))  # 구역 가운데 (같은 전장 틀)
		var dc: Array[int] = []
		for i in 90:
			await process_frame
			_calm(spawner, hp)
			if i >= 30:
				dc.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		var sum := 0
		for v in dc:
			sum += v
		print("ZONESTRIP %s z%d draws_avg %.1f draws_max %d" % [id, zi + 1, float(sum) / dc.size(), dc.max()])
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var at := (img.get_size() - CROP) / 2
		shots.append(img.get_region(Rect2i(at, CROP)))
	main.queue_free()
	for i in 5:
		await process_frame
	return shots


## 적을 치우고 체력을 채운다 (쓰러짐 화면이 그림·그리기 호출을 덮지 않게).
func _calm(spawner: Node, hp: Node) -> void:
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	hp.set("current", 99999)
