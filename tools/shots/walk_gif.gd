extends SceneTree
## 졸병 걷기 gif 프레임: 실제 main 바닥에서 영웅 쪽으로 걸어오는 적 몇을 게임 시각 약 1.4초 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/walk_gif.gd -- <출력 폴더> <전장> <적id> ...
## 출력: f_000.png…, times.txt (tools/shots/frames_to_gif.py).

const CROP := Rect2i(40, 380, 640, 520)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var stage := StringName(args[1])
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	ShotStage.skip_menus(stage)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:
		stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(4.5).timeout
	for i in range(2, args.size()):
		var d := load("res://data/enemies/%s.tres" % args[i]) as EnemyData
		var row := i - 2
		spawner.spawn_at(d, player.global_position + Vector2(-330.0 - 30.0 * (row % 2), -170.0 + 85.0 * row))
	await create_timer(0.45).timeout
	Engine.time_scale = 0.2  # 느린 그리기에서도 칸을 촘촘히
	var t := 0.0
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	while t < 1.4 and shots.size() < 60:
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image().get_region(CROP))
		lines.append("%d " % int(t * 1000.0))
		await create_timer(0.04).timeout
		t += 0.04
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("WALK frames=%d" % shots.size())
	quit()
