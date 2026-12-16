extends SceneTree
## 적 색 전후 (12-16 '원래 색으로 모두', 분석용): 그 전장에 적을 하나씩 세워 게임 화면 그대로(바닥·먹선·테두리·전장 색) 서기 자세를
## 적 둘레만 잘라 찍는다. 전·후 가지에서 같은 도구로 돌려 짝을 만든다 (색 바꾸기 빼기 전·후).
##   godot --path . --resolution 720x1280 -s res://tools/shots/enemy_colour_ba.gd -- <출력 폴더> <전장> <영웅> <id+id+...>
## 나오는 것: <출력 폴더>/<id>.png (CROP 정사각), [ba] 줄.

const CROP := 360
const UP := 320.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/colour_ba_%s.cfg" % a[1]
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(StringName(a[1]), StringName(a[2]))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % a[1]) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	player.set_physics_process(false)
	player.visible = false  # 영웅이 적 칸에 겹치지 않게
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 평타가 졸병을 찍기 전에 쓰러뜨리지 않게
	await _wait(2.0)
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	var base := player.global_position
	for id: String in a[3].split("+", false):
		var path := "res://data/enemies/%s.tres" % id
		if not ResourceLoader.exists(path):
			print("[ba] ", id, " 없음")
			continue
		var d := (load(path) as EnemyData).duplicate() as EnemyData
		d.move_speed = 0.0
		player.global_position = base
		var e := spawner.spawn_at(d, base + Vector2(0, -UP))
		await _wait(0.7)  # 나타나기만 끝내고 바로 멈춘다 (뛰어오르기·돌진 전에)
		if not is_instance_valid(e):
			print("[ba] ", id, " 사라짐")
			continue
		e.process_mode = Node.PROCESS_MODE_DISABLED
		var rig := EnemySprite3D.rig_of(e)
		if rig:
			rig.process_mode = Node.PROCESS_MODE_ALWAYS
			rig.play_body("idle", true, 0.0, 0.0)
		_hide_ui(root)
		for i in 4:
			await RenderingServer.frame_post_draw
		if not is_instance_valid(e):
			print("[ba] ", id, " 사라짐")
			continue
		var img := root.get_texture().get_image()
		var sp: Vector2 = root.get_canvas_transform() * e.global_position
		var c := Vector2i(sp + Vector2(0, -CROP * 0.3))
		var r := Rect2i(c - Vector2i(CROP, CROP) / 2, Vector2i(CROP, CROP)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_png("%s/%s.png" % [out, id])
		print("[ba] ", id, " 3d=", rig != null)
		e.queue_free()
		await _wait(0.3)
	print("BA DONE")
	quit()


## 화면 글·막대(HUD, 체력 막대, 이름표 층)를 숨긴다 — 적과 바닥만.
func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		_hide_ui(c)


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += 1.0 / 60.0
