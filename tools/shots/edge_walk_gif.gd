extends SceneTree
## 가장자리·큰 소품 시안 전후 움직이는 그림 (2026-12-03): 수박밭에서 영웅이 오이 시렁 뒤로 지나가고(앞 가림),
## 오른쪽 끝을 따라 난간(872,724)까지 내려간다(막힘 ㉮). 1/15초마다 찍는다 (capture.yml gif_dir).
## 새 기능을 직접 부르지 않아 전(int)·후 가지에서 같은 스크립트로 찍는다.
## godot --path . --resolution 720x1280 --fixed-fps 15 -s res://tools/shots/edge_walk_gif.gd -- <출력 폴더>

const STEP := 1.0 / 15.0
## (시작 자리, [(목표, 초)...]): 목표를 향해 걷는다 (엄지 끌기 — 걸음 입력은 TouchController가 틀마다 덮어쓴다).
const STICK := Vector2(360, 1000)
const START := Vector2(560, -560)
const LEGS := [[Vector2(820, -560), 0.9], [Vector2(820, -120), 1.6], [Vector2(560, -120), 1.0], [Vector2(869, -32), 1.2],
	[Vector2(872, 724), 3.2]]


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
	GameSettings.hero_id = &"shin_saimdang"
	GameSettings.stage_id = &"chochungdo"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	spawner.active = false
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	player.grant_invulnerability(9999.0)
	player.global_position = START
	for i in 10:
		await process_frame
	DirAccess.make_dir_recursive_absolute(args[0])
	var times := PackedStringArray()
	var now := 0.0
	var n := 0
	var seg_end := 0.0
	var dc: Array[int] = []  # 틀마다 그리기 호출 (전후 비용 비교)
	var finger := STICK
	_touch(STICK, true)
	for leg in LEGS:
		seg_end += leg[1]
		var goal: Vector2 = leg[0]
		while now < seg_end:
			var to := goal - player.global_position
			var want := STICK + (to.normalized() * 110.0 if to.length() > 12.0 else Vector2.ZERO)
			finger = finger.move_toward(want, 45.0)  # 한 틀에 45px 넘게 밀면 튕기기 내닫기로 읽힌다
			_drag(finger)
			await process_frame
			now += STEP
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(img.get_width() / 2, img.get_height() / 2)
			img.save_png(args[0] + "/f_%03d.png" % n)
			times.append("%d" % int(now * 1000.0))
			dc.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			n += 1
		print("[edge-walk] leg to %s ends at %s" % [goal, player.global_position])
	FileAccess.open(args[0] + "/times.txt", FileAccess.WRITE).store_string("\n".join(times))
	_touch(finger, false)
	var sum := 0
	for v in dc:
		sum += v
	print("[edge-walk] frames %d draw_calls avg %.1f max %d" % [n, float(sum) / maxi(dc.size(), 1), dc.max() if dc.size() else 0])
	print("[edge-walk-dc] ", dc)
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
