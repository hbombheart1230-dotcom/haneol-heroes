extends SceneTree
## 실제 게임에서 영웅이 걸어 닿는 곳 (보이지 않는 벽 찾기, 사용자 시험판 13 "사임당 못가는 영역 역시나 이상하게 남아있어"):
## main을 그 무대로 띄우고 구역마다 (ZoneHop._apply) 들어가는 자리에서 격자 칸으로 넓혀 가며, 칸마다 영웅을 놓고 이웃 칸 쪽으로
## 실제 걷기(Player._physics_process: 가속·move_and_slide·막는 것·walk_area 가두기)를 돌려 닿으면 닿는 곳으로 친다.
## 결과: <out>/reach_<구역>.txt — 첫 줄 "rect x y w h step", 둘째 줄 배경 그림 경로, 그 뒤 닿은 칸 "x y" (칸 가운데, 세계 좌표).
## 창을 띄워 돌리면 (--headless 없이, --resolution 720x1280) 구역마다 실제 게임 화면 전체를 찍어 닿은 칸 테두리를 겹친다 (shot_<구역>.png):
## 바닥 그림이 게임에서 실제로 놓인 자리와 걸을 곳이 맞는지.
## godot --headless --path . -s res://tools/probe/walk_reach.gd -- <out 폴더> [무대 id] [영웅 id] [칸 px]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "chochungdo")
	var step := float(a[3]) if a.size() > 3 else 40.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = StringName(a[2] if a.size() > 2 else "shin_saimdang")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.process_mode = Node.PROCESS_MODE_DISABLED
	var player := main.get_node("Player") as Player
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var zh: ZoneHop = null
	for c in main.find_children("*", "", true, false):
		if c is ZoneHop:
			zh = c
	var st: StageTheme = zh._stage if zh else null
	if st == null:
		print("[walk-reach] no zones")
		quit(1)
		return
	for zi in st.zones.size():
		var z: ZoneData = st.zones[zi]
		zh._apply(z, true)
		for e in root.get_tree().get_nodes_in_group(Enemy.GROUP):
			(e as Node).queue_free()
		for i in 4:
			await physics_frame
		player.set_physics_process(false)
		player.grant_invulnerability(9999.0)
		var cells := _flood(player, st.background_rect, step, z.entry)
		player.set_physics_process(true)
		var f := FileAccess.open("%s/reach_%d.txt" % [out, zi], FileAccess.WRITE)
		var r := st.background_rect
		f.store_line("rect %d %d %d %d %d" % [r.position.x, r.position.y, r.size.x, r.size.y, step])
		f.store_line(ZoneLook.path_of(z, st))
		for c: Vector2i in cells:
			f.store_line("%d %d" % [c.x, c.y])
		f.close()
		print("[walk-reach] zone %d %s cells %d" % [zi, z.title, cells.size()])
		if DisplayServer.get_name() != "headless":
			await _shot(player, st.background_rect, step, cells, "%s/shot_%d.png" % [out, zi])
	quit()


## 들어가는 자리 칸부터 네 이웃으로 넓힌다. 칸 = 격자 좌표 (세계 = rect.position + (칸 + 0.5) × step).
func _flood(p: Player, r: Rect2, step: float, entry: Vector2) -> Array:
	var at := func(c: Vector2i) -> Vector2: return r.position + (Vector2(c) + Vector2(0.5, 0.5)) * step
	var start := Vector2i(((WalkArea.clamp_point(p.walk_area, entry) - r.position) / step).floor())
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var out: Array = []
	var n := Vector2i(int(r.size.x / step), int(r.size.y / step))
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		out.append(Vector2i(at.call(c)))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb := c + d
			if seen.has(nb) or nb.x < 0 or nb.y < 0 or nb.x >= n.x or nb.y >= n.y:
				continue
			if _walk(p, at.call(c), at.call(nb), step):
				seen[nb] = true
				queue.append(nb)
	return out


## from에서 to 쪽으로 실제로 걸어 step의 1/3 안까지 가면 true.
func _walk(p: Player, from: Vector2, to: Vector2, step: float) -> bool:
	p.halt()
	p._walk_vel = Vector2.ZERO
	p.global_position = from
	p.set_move_input((to - from).normalized())
	var ok := false
	for i in 24:
		p._physics_process(1.0 / 60.0)
		if p.global_position.distance_to(to) < step / 3.0:
			ok = true
			break
	p.set_move_input(Vector2.ZERO)
	return ok and p.global_position.distance_to(from) > 1.0


## 게임 화면 전체 + 닿은 칸 (옅은 하늘색 칸, 못 가는 곳은 그대로).
func _shot(p: Player, r: Rect2, step: float, cells: Array, path: String) -> void:
	var mark := Node2D.new()
	mark.z_index = 100
	mark.draw.connect(func() -> void:
		for c: Vector2i in cells:
			mark.draw_rect(Rect2(Vector2(c) - Vector2.ONE * step * 0.5, Vector2.ONE * step), Color(0.3, 0.9, 1.0, 0.28)))
	p.get_parent().add_child(mark)
	var cam := root.get_viewport().get_camera_2d()
	var vp := root.get_visible_rect().size
	p.global_position = r.get_center()
	if cam:
		cam.limit_left = -100000
		cam.limit_top = -100000
		cam.limit_right = 100000
		cam.limit_bottom = 100000
		cam.position_smoothing_enabled = false
		var k := minf(vp.x / r.size.x, vp.y / r.size.y)
		cam.zoom = Vector2(k, k)
		cam.global_position = r.get_center()
	for i in 6:
		await process_frame
	if cam:
		cam.zoom = Vector2(minf(vp.x / r.size.x, vp.y / r.size.y), minf(vp.x / r.size.x, vp.y / r.size.y))
		cam.global_position = r.get_center()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	mark.queue_free()
