extends SceneTree
## 기마 발 미끄러짐 전후 gif 프레임 (12-14 사용자 '기마병들 말발굽이랑 이동이 안맞아'): 실제 main 바닥에서 기마 적들이 영웅(멈춤·무적)에게
## 달려와 돌진하는 모습을 게임 시각 secs초 찍는다. 새 기능을 부르지 않아 전(test/20.2)·후 가지에서 같은 스크립트로 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/mount_slip_gif.gd -- <출력 폴더> <전장> <초> <적id> ...
## 출력: f_000.png…, times.txt (tools/shots/frames_to_gif.py).

const SLOW := 0.25
## 화면 가운데 띠만 원래 해상도로 (발과 바닥 무늬가 보이게, gif 폭 360 그대로). 사진기는 고정, 영웅은 띠 오른쪽 밖.
const CROP := Rect2i(180, 500, 360, 280)
const HERO_AT := Vector2(330, 0)
## 한 기병이 띠 안에서 다리와 바닥이 함께 보이게 사진기를 물린다 (Codex 12-14: 너무 확대됨).
const ZOOM_K := 1.0
## 첫 기병을 따라가는 자르기 (몸은 가운데, 바닥이 발밑으로 흐르는 것이 보이게, Codex 12-14).
const FOLLOW := Vector2i(320, 260)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var stage := StringName(args[1])
	var secs := float(args[2])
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
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(4.5).timeout
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	var cam := player.get_node("Camera2D") as Camera2D
	var p0 := player.global_position
	cam.top_level = true  # 사진기를 제자리에 두고 영웅만 옆으로 (기마가 띠를 가로질러 달려오게)
	cam.global_position = p0
	cam.zoom *= ZOOM_K
	player.global_position = p0 + HERO_AT
	var k := 1.0  # "k=0.35": 이동 빠르기 배수 (천천히 걷기 찍기용, 찍기 전용)
	var ids: Array[String] = []
	for i in range(3, args.size()):
		if args[i].begins_with("k="):
			k = float(args[i].substr(2))
		else:
			ids.append(args[i])
	for row in ids.size():
		var d := (load("res://data/enemies/%s.tres" % ids[row]) as EnemyData).duplicate() as EnemyData
		d.move_speed *= k
		spawner.spawn_at(d, p0 + Vector2(-520.0 - 60.0 * row, -80.0 * row))
	Engine.time_scale = SLOW  # 느린 그리기에서도 칸을 촘촘히 (시각은 게임 시각으로 적는다)
	var t := 0.0
	var n := 0
	var lines := PackedStringArray()
	var next := 0.0
	while t < secs and n < 120:
		await process_frame
		t += root.get_process_delta_time()
		if t < next:
			continue
		next = t + 1.0 / 15.0
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var rider := _first_enemy(spawner)
		if rider:
			var at := Vector2i(rider.get_global_transform_with_canvas().origin) - FOLLOW / 2 + Vector2i(0, -30)
			at = at.clamp(Vector2i.ZERO, Vector2i(img.get_width(), img.get_height()) - FOLLOW)
			img = img.get_region(Rect2i(at, FOLLOW))
		else:
			img = img.get_region(Rect2i(CROP.position, FOLLOW))
		img.save_png("%s/f_%03d.png" % [out, n])
		lines.append("%d" % int(t * 1000.0))
		n += 1
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("MOUNT-GIF frames=%d secs=%.2f" % [n, t])
	quit()


func _first_enemy(spawner: Node) -> Enemy:
	for e in spawner.get_children():
		if e is Enemy and not e.is_queued_for_deletion():
			return e
	return null
