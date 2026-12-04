extends SceneTree
## 경복궁 여진 추장 막아 두기 목책 (BossBinds.raise_walls, gyeongbok_palisade): 실제 경복궁 판에 우두머리와 목책 셋을
## 돌진 길 양옆처럼 세우고 찍는다 (사용자 "여진 대장 막는 기구물이 아예 안 보임"). 섰을 때(0.5초)와 사라지기 직전 두 장.
## godot --path . --resolution 720x1280 -s res://tools/shots/palisade_shot.gd -- <출력 폴더> [이름 앞] [gif]
## 결과 줄: PALISADE <이름> draws <n> prims <n>


func _initialize() -> void:
	_run()


func _frames(n: int, each: Callable = Callable()) -> void:
	for i in n:
		await process_frame
		if each.is_valid():
			each.call()


func _shot(name: String, out: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("PALISADE %s draws %d prims %d" % [name, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var tag: String = a[1] if a.size() > 1 else "palisade"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	await _frames(120)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = player.global_position + Vector2(0, -330)
			if e.attack:
				e.attack.hold_left = 9.0
	hold.call()
	await _frames(60, hold)
	var wall: EnemyData = load("res://data/enemies/gyeongbok_palisade.tres")
	var life := 3.0
	for off in [Vector2(-150, -120), Vector2(150, -120), Vector2(-150, 40), Vector2(150, 40)]:  # 돌진 길 양옆
		var w := sp.spawn_at(wall, player.global_position + off)
		if w:
			Lifetime.attach(sp, w, life)
			if a.size() > 2 and a[2] == "gif":  # 영웅 공격·기술에 부서지지 않게 (그림만 본다: 서기부터 무너지기까지)
				w.health.max = 99999
				w.health.current = 99999
	if a.size() > 2 and a[2] == "gif":  # 프레임 폴더 (f_000.png… + times.txt, capture.yml gif_dir): 서기부터 사라질 때까지 0.1초마다
		player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅이 자동으로 쳐서 목책(체력 90)을 부수지 않게 — 그림만 본다
		var dir := out.path_join(tag)
		DirAccess.make_dir_recursive_absolute(dir)
		var times := PackedStringArray()
		for i in int((life + 0.3) * 10.0):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir.path_join("f_%03d.png" % i))
			times.append("%d 0" % (i * 100))
			await _frames(6, hold)
		FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE).store_string("
".join(times) + "
")
		quit()
		return
	await _frames(30, hold)  # 0.5초: 섰을 때
	await _shot(tag + "_up", out)
	await _frames(int((life - 0.75) * 60.0), hold)  # 사라지기 직전
	await _shot(tag + "_end", out)
	quit()
