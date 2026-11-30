extends SceneTree
## 하데스 비교 안 A 움직이는 그림: 영웅이 오른쪽·왼쪽·위로 달리다 서기를 되풀이 (출발 숙임·멈춤 젖힘·걸음 먼지·발소리 박자),
## 병사 셋·궁수 하나가 다가오고 쏜다 (잡몹 속도·탄이 화면 끝까지). 1/15초마다 찍어 폴더에 남긴다 (frames_to_gif.py로 GIF).
## godot --path . --resolution 720x1280 -s res://tools/shots/hades_move_gif.gd -- <영웅 id> <전장 id> <출력 폴더>

const STEP := 1.0 / 15.0
const STICK := Vector2(360, 1000)
## (방향, 초): 방향 0이면 손 뗌.
const PLAN := [[Vector2.RIGHT, 1.1], [Vector2.ZERO, 0.6], [Vector2.LEFT, 1.1], [Vector2.ZERO, 0.6], [Vector2.UP, 0.9], [Vector2.ZERO, 0.8]]

var main: Node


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
	GameSettings.hero_id = StringName(args[0])
	GameSettings.stage_id = StringName(args[1])
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	spawner.active = false
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.RUN
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	player.grant_invulnerability(9999.0)
	var from := player.global_position
	var ids := ["waegun_soldier", "waegun_soldier", "waegun_soldier", "archer"]
	for i in ids.size():
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		spawner.spawn_at(d, from + Vector2(-260.0 + 170.0 * i, -520.0))
	await process_frame
	DirAccess.make_dir_recursive_absolute(args[2])
	var times := PackedStringArray()
	var t0 := Time.get_ticks_msec() / 1000.0
	var next := 0.0
	var n := 0
	var seg_end := 0.0
	var down := false
	for seg in PLAN:
		seg_end += seg[1]
		var dir: Vector2 = seg[0]
		if dir == Vector2.ZERO and down:
			_touch(STICK, false)
			down = false
		elif dir != Vector2.ZERO:
			if not down:
				_touch(STICK, true)
				down = true
			_drag(STICK + dir * 110.0)
		while Time.get_ticks_msec() / 1000.0 - t0 < seg_end:
			await process_frame
			var now := Time.get_ticks_msec() / 1000.0 - t0
			if dir != Vector2.ZERO:
				_drag(STICK + dir * 110.0)
			if now >= next:
				next += STEP
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(img.get_width() / 2, img.get_height() / 2)
				img.save_png(args[2] + "/f_%03d.png" % n)
				times.append("%d" % int(now * 1000.0))
				n += 1
	FileAccess.open(args[2] + "/times.txt", FileAccess.WRITE).store_string("\n".join(times))
	print("[hades-move-gif] %s at %s frames %d" % [args[0], args[1], n])
	quit()


func _touch(at: Vector2, is_down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = at
	ev.pressed = is_down
	root.push_input(ev, true)


func _drag(at: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = at
	root.push_input(ev, true)
