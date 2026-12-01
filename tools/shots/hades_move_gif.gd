extends SceneTree
## 하데스 비교 안 A 움직이는 그림: 영웅이 오른쪽·왼쪽·위로 달리다 서기를 되풀이 (출발 숙임·멈춤 젖힘·걸음 먼지·발소리 박자),
## 병사 셋·궁수 하나가 다가오고 쏜다 (잡몹 속도·탄이 화면 끝까지). 1/15초마다 찍어 폴더에 남긴다 (frames_to_gif.py로 GIF).
## 덧붙임 (실험 비교용, 데이터는 그대로): -- ... <출력 폴더> [plan|zigzag] [출발 시간 배율] [멈춤 시간 배율]
## godot --path . --resolution 720x1280 --fixed-fps 15 -s res://tools/shots/hades_move_gif.gd -- <영웅 id> <전장 id> <출력 폴더>
## --fixed-fps 15: 한 프레임 = 게임 1/15초 (PNG 저장이 느려도 프레임이 빠지지 않게, 시간은 게임 시간으로 센다).

const STEP := 1.0 / 15.0
const STICK := Vector2(360, 1000)
## 엄지가 한 프레임(1/15초)에 미는 거리(px): 45 → 675px/s, 튕기기 내닫기 문턱(800px/s) 아래.
const FINGER_STEP := 45.0
## (방향, 초): 방향 0이면 손 뗌.
const PLAN := [[Vector2.RIGHT, 1.1], [Vector2.ZERO, 0.6], [Vector2.LEFT, 1.1], [Vector2.ZERO, 0.6], [Vector2.UP, 0.9], [Vector2.ZERO, 0.8]]
## 지그재그 (실험 M2 출발·멈춤·꺾기): 바로 뒤집기 셋, 멈춤, 위·아래 뒤집기, 멈춤.
const ZIGZAG := [[Vector2.RIGHT, 0.6], [Vector2.LEFT, 0.5], [Vector2.RIGHT, 0.5], [Vector2.ZERO, 0.5], [Vector2.UP, 0.5],
	[Vector2.DOWN, 0.5], [Vector2.ZERO, 0.6]]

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
	var now := 0.0  # 게임 시간 (--fixed-fps 15면 프레임마다 STEP)
	var n := 0
	var seg_end := 0.0
	var down := false
	var finger := STICK
	var plan: Array = ZIGZAG if args.size() > 3 and args[3] == "zigzag" else PLAN
	if args.size() > 5:  # 이 실행에서만 영웅 가감속 배율 (실험 A/B/C를 한 판에서 비교)
		player.move_accel_time *= float(args[4])
		player.move_decel_time *= float(args[5])
	for seg in plan:
		seg_end += seg[1]
		var dir: Vector2 = seg[0]
		if dir == Vector2.ZERO and down:
			_touch(STICK, false)
			down = false
		elif dir != Vector2.ZERO:
			if not down:
				_touch(STICK, true)
				down = true
				finger = STICK
		while now < seg_end:
			await process_frame
			now += STEP
			if dir != Vector2.ZERO:  # 엄지처럼 밀어 간다 (한 프레임에 110px 뛰면 튕기기 내닫기로 읽힘)
				finger = finger.move_toward(STICK + dir * 110.0, FINGER_STEP)
				_drag(finger)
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
