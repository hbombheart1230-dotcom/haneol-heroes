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
		# 그림 저장이 느려 물리가 따라잡으면 수명이 몇 장 만에 끝난다: 수명·그림 시계를 손으로 0.1초씩 민다
		var clocks: Array = []
		for c in sp.get_children():
			if c is Lifetime:
				(c as Lifetime).set_physics_process(false)
				clocks.append(c)
		await process_frame
		var arts: Array = []
		for c in sp.get_children():
			if c is Enemy and c.has_node(^"PalisadeArt"):
				var pa: Node = c.get_node(^"PalisadeArt")
				pa.set_process(false)
				arts.append(pa)
		var dir := out.path_join(tag)
		DirAccess.make_dir_recursive_absolute(dir)
		var times := PackedStringArray()
		for i in int((life + 0.2) * 10.0):
			for pa: Node in arts:
				if is_instance_valid(pa):
					pa.call(&"_process", 0.1)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir.path_join("f_%03d.png" % i))
			times.append("%d 0" % (i * 100))
			for l: Lifetime in clocks:
				if is_instance_valid(l):
					l.left -= 0.1
					if l.left <= 0.0 and is_instance_valid(l.target):
						l.target.queue_free()
		FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE).store_string(String.chr(10).join(times) + String.chr(10))
		quit()
		return
	await _frames(30, hold)  # 0.5초: 섰을 때
	await _shot(tag + "_up", out)
	await _frames(int((life - 0.75) * 60.0), hold)  # 사라지기 직전
	await _shot(tag + "_end", out)
	quit()
