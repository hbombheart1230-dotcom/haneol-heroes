extends SceneTree
## 우두머리 격파 '승리' 연출 캡처: 우두머리를 불러 단번에 쓰러뜨리고 연출 장면을 실제 시간 간격으로 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/victory_shot.gd -- <출력 폴더> <무대 id> <영웅 id>

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1])
	GameSettings.hero_id = StringName(a[2])
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.health.max = 99999
	player.health.current = 99999
	var boss := spawner.spawn_boss()
	await _wait(4.0)
	var sc := main.get("seal_choice") as SealChoice
	for i in 10:
		if sc == null or not sc.is_open():
			break
		sc.pick(0)
		await _wait(0.3)
	boss.global_position = player.global_position + Vector2(0, -260)
	await _wait(0.3)
	boss.health.kill()
	var t0 := Time.get_ticks_msec()
	var i := 0
	for s in [0.2, 0.6, 0.9, 1.2, 1.7, 2.2]:
		while float(Time.get_ticks_msec() - t0) / 1000.0 < s:
			await process_frame
		await process_frame
		root.get_texture().get_image().save_png(out.path_join("victory_%d.png" % i))
		i += 1
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
