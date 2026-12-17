extends SceneTree
## 오이당 거인 전후 gif 낱장 (12-14): 초충도 · 사임당, 영웅을 오이당 아래 멀리 세워 두고(무적) 10장/초로 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/oidang_gif_shot.gd -- <출력 폴더> [초=9] [거리=470] [필살=0] [close] [off]
## close: 찍는 동안 1초마다 영웅을 거인 몸 안(배 밑·옆)과 몸 밖으로 옮겨 붙어 싸우는 장면 (12-14 겹침 먹 테두리 확인).
const CLOSE: Array[Vector2] = [Vector2(0, -30), Vector2(70, -90), Vector2(-150, 10), Vector2(-40, -60), Vector2(160, 40), Vector2(20, 10)]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0]
	var secs := float(args[1]) if args.size() > 1 else 9.0
	var far := float(args[2]) if args.size() > 2 else 470.0
	var beat := args.size() > 3 and args[3] == "1"
	var close := args.size() > 4 and args[4] == "close"
	var off := args.size() > 5 and args[5] == "off"  # 비교용 전: 겹침 테두리·거인 번쩍 약하게 끔
	GameSettings.settings_path = OS.get_user_data_dir() + "/oidang_shot_settings.cfg"
	ShotStage.skip_menus(&"chochungdo", &"shin_saimdang")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.grant_invulnerability(999.0)
	var boss := spawner.spawn_boss()
	if off:
		var od := OverlapRimData.get_default()
		od.color = Color(od.color, 0.0)
		boss.data.look_size = 0.0
	var at := player.global_position + Vector2(-30, -far)
	boss.global_position = at
	await _wait(4.5)
	ShotStage.move_hero(main, at + Vector2(30, far))
	if beat:
		for i in 40:
			if boss.attack.state == EnemyAttack.State.READY and not boss.attack.is_chaining():
				break
			await _wait(0.1)
		var bb := BossBigBeat.of(boss)
		if bb:
			bb._arm(boss.attack)
	var n := int(secs * 10.0)
	var t0 := Time.get_ticks_msec()
	for i in n:
		if close and i % 10 == 0 and is_instance_valid(boss):
			ShotStage.move_hero(main, boss.global_position + CLOSE[(i / 10) % CLOSE.size()])
		while Time.get_ticks_msec() - t0 < i * 100:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("f%03d.png" % i))
	quit()


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
