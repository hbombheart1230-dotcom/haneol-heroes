extends SceneTree
## 구역마다 걸을 수 있는 곳 한눈에 (12-08 "묵포도 전장 왜 이렇게 좁아"): 구역을 게임 그대로 띄우고 카메라를 물려 배경 전체를 담은 뒤
## 지금 걸을 곳(EnemySpawner.walk_area)을 빨간 선으로 겹쳐 찍는다. 같은 스크립트로 전·후 가지를 찍어 비교 (점검용 그림, 게임 화면 아님).
## godot --path . --resolution 720x1280 -s res://tools/shots/zone_walk_overview_shot.gd -- <무대 id> <영웅 id> <출력 폴더>
## 결과 줄: WALK <무대> z<n> w <가로> h <세로> area <넓이>

const FIT_ZOOM := 0.36  # 720×1280 창에 배경 약 1870×3350을 담는 배율 (넓힌 묵포도도 같은 배율로 비교)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0])
	var out: String = a[2]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var main: Node = await ShotStage.open(self, stage, StringName(a[1]))
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := player.get_node("Camera2D") as Camera2D
	var play_zoom := cam.zoom
	var lim := [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	for i in hop.plan.zones.size():
		hop.plan.current = i
		hop._apply(hop.plan.zone(), true)
		await create_timer(1.5).timeout
		var poly := spawner.walk_area
		var line := Line2D.new()
		line.points = poly
		line.closed = true
		line.width = 10.0
		line.default_color = Color(1, 0, 0)
		line.z_index = 4000
		main.add_child(line)
		player.global_position = Vector2.ZERO
		cam.limit_left = -100000
		cam.limit_top = -100000
		cam.limit_right = 100000
		cam.limit_bottom = 100000
		cam.zoom = Vector2.ONE * FIT_ZOOM
		cam.reset_smoothing()
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_z%d.png" % [out, stage, i + 1])
		line.visible = false  # 게임 그대로의 한 화면 (영웅은 구역 가운데, 카메라 게임 배율·한계)
		cam.zoom = play_zoom
		cam.limit_left = lim[0]
		cam.limit_top = lim[1]
		cam.limit_right = lim[2]
		cam.limit_bottom = lim[3]
		var c := Vector2.ZERO
		for p in poly:
			c += p
		player.global_position = c / poly.size()
		player.process_mode = Node.PROCESS_MODE_INHERIT
		await create_timer(0.6).timeout
		player.process_mode = Node.PROCESS_MODE_DISABLED
		cam.reset_smoothing()
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_play_z%d.png" % [out, stage, i + 1])
		var r := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			r = r.expand(p)
		print("WALK %s z%d w %d h %d area %d" % [stage, i + 1, r.size.x, r.size.y, absf(_area(poly))])
		line.queue_free()
	quit()


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		s += p.x * q.y - q.x * p.y
	return s * 0.5
