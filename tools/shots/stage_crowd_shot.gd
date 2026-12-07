extends SceneTree
## 실제 전장 장면 (판 그대로, 영웅 무적·제자리): 적이 n마리 넘게 몰려오면 정지 그림 한 장 + 걷기·싸움 짧은 묶음 (gif용)과
## 그 동안의 그리기 호출 평균·최대. 같은 스크립트로 전·후 가지를 찍어 새 적 그림을 비교한다 (2026-12-07 신라 왜 시트).
## godot --path . --resolution 720x1280 -s res://tools/shots/stage_crowd_shot.gd -- <무대 id> <영웅 id> <출력 폴더> [적 수=8] [최대 초=150]
## 출력: <폴더>/scene.png, <폴더>/walk/f_000.png… + times.txt. 결과 줄: CROWD alive <n> draws_avg <n> draws_max <n>

const FRAMES := 36  # 30fps로 1.2초


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[2]
	var want := int(a[3]) if a.size() > 3 else 8
	var secs := float(a[4]) if a.size() > 4 else 150.0
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(a[0]), StringName(a[1]))
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var seal := main.get("seal_choice") as SealChoice
	player.grant_invulnerability(99999.0)
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < secs:
		await process_frame
		player.get_node("Health").set("current", 99999)
		if seal and seal.is_open():
			seal.pick(0)
			continue
		if _alive(spawner) >= want:
			break
	for i in 45:  # 몰려와 붙을 때까지 조금 더
		await process_frame
	DirAccess.make_dir_recursive_absolute(out.path_join("walk"))
	var fl := FileAccess.open(out.path_join("walk/times.txt"), FileAccess.WRITE)
	var dc: Array[int] = []
	var start := Time.get_ticks_msec()
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		dc.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		root.get_texture().get_image().save_png(out.path_join("walk/f_%03d.png" % i))
		fl.store_line("%d" % (Time.get_ticks_msec() - start))
		if i == FRAMES / 2:
			root.get_texture().get_image().save_png(out.path_join("scene.png"))
		await process_frame
	fl.close()
	var sum := 0
	for v in dc:
		sum += v
	print("CROWD alive %d draws_avg %.1f draws_max %d" % [_alive(spawner), float(sum) / dc.size(), dc.max()])
	quit()


func _alive(spawner: EnemySpawner) -> int:
	var n := 0
	for c in spawner.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead():
			n += 1
	return n
