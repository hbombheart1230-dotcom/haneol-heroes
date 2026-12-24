extends SceneTree
## 전장의 장치·아군 지원을 하나씩 게임 화면으로 (12-24 troops-29): 제 전장의 진짜 main, 영웅 앞에 졸병 여덟.
## 장치 하나만 세우고 바로 예고시켜 예고 셋 · 치는 순간 · 여운 넷 = 여덟 칸 (화면 전체를 2/3로 줄여 4×2).
## --resolution 540x960 --fixed-fps 60 -s res://tools/shots/field_board.gd -- <출력 폴더> <무대> <영웅> <장치 자료 이름[:세울 적]…>
##   장치 이름 = data/stages/hazards 또는 data/stages/setpieces 의 tres. → <출력>/<장치>.png, 로그 "FIELD <장치> kind=.. idle=.. busy=.."

const CELL := Vector2i(360, 640)

var main: Node
var p: Player
var sp: EnemySpawner
var host: StageHazards
var home := Vector2.ZERO
var _draws := 0
var _free_foes := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	Engine.max_physics_steps_per_frame = 1
	DirAccess.make_dir_recursive_absolute(a[0])
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	sp = main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	host = (main.get_node("Arena") as Arena).hazards
	p.health.max = 999999
	p.health.current = 999999
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var empty: Array[StageHazardData] = []
	host.setup(empty)
	for i in 240:  # 물결 글 띠가 걷힐 때까지
		await _tick()
	home = p.global_position
	var st := load("res://data/stages/%s.tres" % a[1]) as StageTheme
	var grunt: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for spec in a.slice(3):
		var f := String(spec).split(":")
		await _item(f[0], (load("res://data/enemies/%s.tres" % f[1]) as EnemyData) if f.size() > 1 else grunt)
	quit()


func _item(id: String, foe: EnemyData) -> void:
	var path := "res://data/stages/hazards/%s.tres" % id
	if not ResourceLoader.exists(path):
		path = "res://data/stages/setpieces/%s.tres" % id
	var d := load(path) as StageHazardData
	if d == null:
		print("FIELD %s none" % id)
		return
	for c in get_nodes_in_group(Enemy.GROUP):
		if c is Enemy:
			c.queue_free()
	_free_foes = false
	var list: Array[StageHazardData] = [d]
	host.setup(list)
	p.global_position = home
	p.set_move_input(Vector2.ZERO)
	for i in 4:
		await _tick()
	var node := host.get_child(host.get_child_count() - 1) if host.get_child_count() > 0 else null
	if node == null:
		print("FIELD %s no node" % id)
		return
	var places := d.places()
	var spot := home + Vector2(0, -200)
	var kind := "event"
	if node is LaneStrike:
		kind = "lane"
		var row: Vector3 = (node as LaneStrike).data.rows[(node as LaneStrike).data.rows.size() / 2]
		p.global_position = Vector2((row.y + row.z) * 0.5, row.x + 170.0)
		spot = Vector2((row.y + row.z) * 0.5, row.x)
	elif not (node is BattleEvent) and places.size() > 0:
		kind = "fire" if node is GrassFire else ("keg" if node is PowderKegs else ("cover" if d is CoverData else "grass"))
		var best := 0
		for i in places.size():  # 영웅 시작 자리에서 가장 가까운 것
			if Vector2(places[i].x, places[i].y).distance_to(home) < Vector2(places[best].x, places[best].y).distance_to(home):
				best = i
		spot = Vector2(places[best].x, places[best].y)
		p.global_position = spot + Vector2(0, 200)
	_free_foes = kind == "grass"  # 풀숲: 적이 영웅을 놓치는지 보이게 움직인다
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()
	for i in 8:
		var q := spot + Vector2((i % 4 - 1.5) * 95.0, (i / 4) * 90.0 - 60.0)
		if kind == "cover":
			q = spot + Vector2((i % 4 - 1.5) * 80.0, -230.0 - (i / 4) * 70.0)
		var e := sp.spawn_at(foe, q)
		if e:
			if e.attack and kind != "cover":
				e.attack.hold(9999.0)
	for i in 40:
		await _tick()
	_draws = 0
	for i in 20:
		await RenderingServer.frame_post_draw
		_draws = maxi(_draws, _calls())
		await _tick()
	var idle := _draws
	_draws = 0
	var w := int(maxf(d.warn_time, 0.2) * 60.0)
	var picks: Array = [int(0.15 * w), int(0.55 * w), int(0.95 * w), w + 3, w + 12, w + 30, w + 60, w + 110]
	match kind:
		"event":
			var ev := node as BattleEvent
			ev.set_piece = null
			ev.begin_warn()
			ev.clock.warn = maxf(d.warn_time, 0.0001)
			var aft := int((ev.show_node.after_time() if ev.show_node else 0.0) * 60.0)
			picks = [int(0.15 * w), int(0.55 * w), int(0.95 * w), w + 3, w + 12, w + maxi(30, int(aft * 0.35)), w + maxi(60, int(aft * 0.7)), w + maxi(110, aft + 20)]
		"lane":
			(node as LaneStrike)._begin_warn()
			(node as LaneStrike).clock.warn = maxf(d.warn_time, 0.0001)
		"fire":
			var fire := node as GrassFire
			fire.ember = fire._pick_ember()
			fire.clock.warn = maxf(d.warn_time, 0.0001)
			picks = [int(0.3 * w), int(0.9 * w), w + 6, w + 40, w + 100, w + 180, w + 270, w + 360]
		"keg":
			var kegs := node as PowderKegs
			var k := 0
			for i in kegs.plan.at.size():
				if kegs.plan.at[i].distance_to(spot) < kegs.plan.at[k].distance_to(spot):
					k = i
			kegs.light(k)
			w = int((node as PowderKegs).data.fuse_time * 60.0)
			picks = [2, int(0.5 * w), int(0.95 * w), w + 3, w + 10, w + 24, w + 50, w + 100]
		"grass":
			picks = [2, 25, 50, 75, 100, 130, 160, 200]
		"cover":
			picks = [10, 60, 110, 150, 190, 230, 270, 310]
	var cells: Array[Image] = []
	for i in int(picks[-1]) + 2:
		p.health.current = p.health.max
		if kind == "grass":  # 영웅이 풀숲으로 걸어 들어간다 (숨는 순간)
			p.set_move_input(Vector2.UP if i < 75 else Vector2.ZERO)
		await _tick()
		if i in picks:
			cells.append(await _shot())
		elif i % 4 == 0:
			_draws = maxi(_draws, _calls())
	p.set_move_input(Vector2.ZERO)
	var sheet := Image.create(CELL.x * 4, CELL.y * 2, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i((i % 4) * CELL.x, (i / 4) * CELL.y))
	sheet.save_png("%s/%s.png" % [(OS.get_cmdline_user_args()[0]), id])
	print("FIELD %s kind=%s warn=%.2f idle=%d busy=%d" % [id, kind, d.warn_time, idle, _draws])


func _tick() -> void:
	for e in get_nodes_in_group(Enemy.GROUP):  # 세운 졸병은 제자리 (맞고 밀리는 것은 그대로)
		if e is Enemy and not _free_foes:
			(e as Enemy).speed_mult = 0.0
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	await process_frame


func _calls() -> int:
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _shot() -> Image:
	await RenderingServer.frame_post_draw
	_draws = maxi(_draws, _calls())
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return img
