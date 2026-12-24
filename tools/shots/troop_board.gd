extends SceneTree
## 졸병·정예·중장을 게임 크기로 한 장씩 (12-24 troops-29): 제 전장의 진짜 main에서 적을 하나씩 세워
##   첫 줄 = 걷기 둘 · 맞음 둘 · 쓰러짐 셋, 그 아래 줄마다 공격 하나 = 예고 셋 (25·60·95%) · 때림 (+1·+6·+14·+32틀).
## 영웅은 그 전장의 영웅, 실제로 맞고 (체력만 큼) 실제로 쳐서 죽인다. 칸은 화면 1:1 (줄이지 않음).
## --resolution 540x960 --fixed-fps 60 -s res://tools/shots/troop_board.gd -- <출력 폴더> <무대> <영웅> <난이도> <적 자료 이름…>
##   → <출력>/<적>.png, 로그 "TROOP <적> row <n> <공격 이름>", "TROOP <적> draws walk=.. attack=.. hit=.. death=.."

const CELL := Vector2i(240, 380)
const COLS := 7
const MAX_ATTACKS := 3

var p: Player
var main: Node
var sp: EnemySpawner
var home := Vector2.ZERO
var _draws := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var mode := int(a[3])
	SkillGrowthData.mode = mode
	DirAccess.make_dir_recursive_absolute(a[0])
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 300:  # 물결 글 띠가 걷힐 때까지
		await _tick()
	sp = main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.health.max = 999999
	p.health.current = 999999
	sp.active = false
	sp.difficulty_mode = mode
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(empty)
	home = p.global_position
	for id in a.slice(4):
		await _one(id, a[0], mode)
	quit()


func _hero(on: bool) -> void:
	p.set_physics_process(on)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	p.set_move_input(Vector2.ZERO)


func _one(id: String, out: String, mode: int) -> void:
	for c in get_nodes_in_group(Enemy.GROUP):
		if c is Enemy:
			c.queue_free()
	_hero(false)
	p.global_position = home
	for i in 6:
		await _tick()
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	if d == null:
		print("TROOP %s none" % id)
		return
	d = BossDraw.apply(d, 7, -1, mode, mode).duplicate()
	d.xp = 0  # 경지가 올라 영웅 그림이 바뀌지 않게
	var e := sp.spawn_at(d, home + Vector2(-250, -70), Callable(), true)
	if e == null:
		print("TROOP %s spawn failed" % id)
		return
	e.difficulty_mode = mode
	e.health.max = 999999
	e.health.current = 999999
	var rows: Array = []
	var notes: PackedStringArray = []
	# 걷기: 치지 않고 옆에서 걸어 온다.
	var row0: Array[Image] = []
	_draws = 0
	for i in 50:
		p.global_position = home
		p.health.current = p.health.max
		if e.attack:
			e.attack.hold(0.3)
		await _tick()
		if i == 22 or i == 40:
			row0.append(await _cell(_scr(e.global_position) + Vector2(0, -30)))
	notes.append("walk=%d" % _draws)
	# 공격: 가진 공격을 차례로 (셋까지).
	var list: Array = []
	if e.attack:
		list = e.attack.patterns.duplicate() if e.attack.patterns.size() > 0 else ([e.attack.data] if e.attack.data else [])
	var seen := {}
	_draws = 0
	for q: EnemyAttackData in list:
		if q == null or seen.has(q) or seen.size() >= MAX_ATTACKS or not is_instance_valid(e):
			continue
		seen[q] = true
		var far := clampf(q.min_range + 40.0, 130.0, 300.0) if q.min_range > 0.0 else 150.0
		if q.trigger_range > 350.0:
			far = maxf(far, 250.0)
		e.global_position = home + Vector2(0, -far)
		e.velocity = Vector2.ZERO
		for i in 14:
			p.global_position = home
			e.attack.hold(0.3)
			await _tick()
		e.attack.cancel()
		e.attack.data = q
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, p)
		EnemyActions.on_windup(e)
		var mid := (_scr(home) + _scr(e.global_position)) * 0.5 + Vector2(0, -20)
		var wind: Array = []  # [비율, 그림]
		var after: Array[Image] = []
		var n_after := 0
		var hit_at := -1
		for i in 320:
			p.global_position = home
			p.health.current = p.health.max
			await _tick()
			if not is_instance_valid(e):
				break
			if e.attack.state == EnemyAttack.State.WINDUP and n_after == 0:
				if i % 2 == 0:
					wind.append([e.attack.windup_ratio(), await _cell(mid)])
			else:
				n_after += 1
				var shoot := q.kind == EnemyAttackData.Kind.SHOOT
				if hit_at < 0 and p.health.current < p.health.max:
					hit_at = n_after
				if shoot:  # 쏘기: 쏜 순간 둘 + 닿은 순간 둘 (닿는 때는 거리마다 달라 맞은 틀에서 센다)
					if n_after in [1, 6] or (hit_at >= 0 and n_after - hit_at in [1, 5]):
						after.append(await _cell(mid))
				elif n_after in [1, 6, 14, 32]:
					after.append(await _cell(mid))
				if after.size() >= 4 or n_after > (90 if shoot else 34):
					break
		var row: Array[Image] = []
		for want: float in [0.25, 0.6, 0.95]:
			var best: Image = null
			var bd := 9.0
			for w: Array in wind:
				if absf(float(w[0]) - want) < bd:
					bd = absf(float(w[0]) - want)
					best = w[1]
			row.append(best)
		row.append_array(after)
		rows.append(row)
		var tag := q.move_name if q.move_name != "" else (String(q.resource_name) if String(q.resource_name) != "" else q.resource_path.get_file().get_basename())
		print("TROOP %s row %d %s kind=%d windup=%.2f" % [id, rows.size(), tag.replace(" ", "_"), q.kind, q.windup])
		if is_instance_valid(e):
			e.attack.cancel()
			e.attack.hold(9999.0)
		for i in 24:
			p.global_position = home
			await _tick()
	notes.append("attack=%d" % _draws)
	# 맞음·쓰러짐: 영웅이 진짜로 친다.
	for phase in 2:
		if not is_instance_valid(e) or e.health.is_dead():
			break
		_draws = 0
		var gap := e.body_radius * maxf(EnemySprite.look(e), 1.0) * 0.8 + 46.0
		e.global_position = home + Vector2(0, -gap)
		e.velocity = Vector2.ZERO
		p.global_position = home
		p.facing = Vector2.UP
		_hero(true)
		if phase == 1:
			e.health.current = 1
		var serial := Feedback.hit_serial
		var since := -1
		var at := _scr(e.global_position) + Vector2(0, -40)
		var picks := [2, 7] if phase == 0 else [3, 12, 30]
		for i in 200:
			p.set_move_input(Vector2.ZERO)
			p.health.current = p.health.max
			if is_instance_valid(e) and e.attack:
				e.attack.hold(1.0)
			if since < 0 and i % 2 == 0:
				(p.get_node("SkillCaster") as SkillCaster).combo_tap()
			await _tick()
			if since < 0:
				var dead := not is_instance_valid(e) or e.health.is_dead()
				if (phase == 0 and Feedback.hit_serial != serial) or (phase == 1 and dead):
					since = 0
				elif is_instance_valid(e):
					at = _scr(e.global_position) + Vector2(0, -40)
			if since >= 0:
				since += 1
				if since in picks:
					row0.append(await _cell(at))
				if since > picks[-1]:
					break
		_hero(false)
		notes.append(("hit=%d" if phase == 0 else "death=%d") % _draws)
		for i in 20:
			await _tick()
	rows.push_front(row0)
	var sheet := Image.create(CELL.x * COLS, CELL.y * rows.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.5, 0.5, 0.5))
	for r in rows.size():
		for c in mini((rows[r] as Array).size(), COLS):
			var img: Image = rows[r][c]
			if img:
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, r * CELL.y))
	sheet.save_png("%s/%s.png" % [out, id])
	print("TROOP %s draws %s elite=%s look=%.0f" % [id, " ".join(notes), d.is_elite, d.look_size])


func _tick() -> void:
	if main.is_choosing():  # 처치로 고르기가 열리면 첫 패
		main.seal_choice.pick(0)
		paused = false
	await process_frame


## 세계 자리 → 찍힌 그림의 픽셀 자리.
func _scr(world: Vector2) -> Vector2:
	return root.get_canvas_transform() * world * Vector2(root.size) / root.get_visible_rect().size


func _cell(center: Vector2) -> Image:
	await RenderingServer.frame_post_draw
	_draws = maxi(_draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var c := (Vector2i(center) - CELL / 2).clamp(Vector2i.ZERO, img.get_size() - CELL)
	return img.get_region(Rect2i(c, CELL))
