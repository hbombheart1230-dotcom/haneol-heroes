extends SceneTree
## 매 틀 다시 그리기 비용과 픽셀 같음 (끊김 12-29, fix/redraw-less-37). 졸병 n명이 같은 틱에 함께 예고한다.
## cost: 그 예고 동안 한 틀의 _draw 횟수(클래스별)와 스크립트 시간(물리 + 처리 + 그리기 부름). 옛 판·새 판에 똑같이 돌려 견준다.
## pixel: 멈춘 같은 틀을 (1) 지금 그대로 (2) 모두 억지로 다시 (3) 졸병 채움 층을 떼고 예전 길로 — 세 장이 같은지. 대조 = 아무것도 안 한 두 장.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/perf/redraw_cost.gd -- <OUT> <cost|pixel> <무대> [난이도 0~2] [n]

const Tick := preload("res://tools/perf/redraw_cost_tick.gd")
var main: Node
var player: Player
var foes: Array[Enemy] = []
var counts := {}
var tick: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var mode := args[1]
	var stages := args[2].split("+")
	var level := int(args[3]) if args.size() > 3 else 0
	var n := int(args[4]) if args.size() > 4 else 30
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for stage in stages:
		seed(7)
		main = await ShotStage.open(self, StringName(stage), &"yi_sun_sin")
		player = main.get_node("Player") as Player
		player.grant_invulnerability(9999.0)
		await _frames(230)
		_spawn(stage, n, level, mode == "pixel")
		await _frames(60)
		if mode == "cost":
			await _cost(stage, level)
		else:
			await _pixel(stage, level, out)
		main.queue_free()
		foes.clear()
		await _frames(20)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _spawn(stage: String, n: int, level: int, mixed: bool) -> void:
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var kinds: Array[EnemyData] = []
	for w in st.waves.waves:
		for d: EnemyData in w.enemies:
			if d and d.attack and not (d.is_boss or d.is_elite or d.boss_feel or d.super_armor) and not kinds.has(d) \
					and (mixed or d.attack.kind != EnemyAttackData.Kind.SHOOT):
				kinds.append(d)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 99
	for i in n:
		var at := player.global_position + Vector2.from_angle(TAU * i / 15.0 + 0.2 * (i / 15)) * (130.0 if i < 15 else 270.0)
		var e := sp.spawn_at(kinds[i % kinds.size()], at)
		if e == null:
			continue
		e.ai_seed = i
		e.difficulty_mode = level
		e.health.max = 10000000
		e.health.current = 10000000
		foes.append(e)
	print("[redraw] %s 졸병 %d종 %d명 난이도 %d" % [stage, kinds.size(), foes.size(), level])


## 모두 같은 틱에 예고 (대형 FormationBrain과 같은 부름).
func _volley() -> int:
	var k := 0
	for e in foes:
		if is_instance_valid(e) and e.attack:
			if e.attack.state != EnemyAttack.State.READY:
				continue
			if e.attack.begin_windup(e.global_position, player):
				EnemyActions.on_windup(e)
				k += 1
	return k


func _on_draw(kind: String) -> void:
	counts[kind] = int(counts.get(kind, 0)) + 1


func _cost(stage: String, level: int) -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅이 치지 않게: 옛 판·새 판이 같은 싸움
	tick = Tick.new()
	root.add_child(tick)
	for e in foes:
		for c: Node in [e] + e.find_children("*", "CanvasItem", true, false):
			var sc: Script = c.get_script()
			(c as CanvasItem).draw.connect(_on_draw.bind(String(sc.get_global_name()) if sc and sc.get_global_name() != &"" else String(c.name)))
	for round in 3:
		for t in 600:  # 모두 준비될 때까지
			if foes.all(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.READY):
				break
			for e in foes:
				e.attack.hold(0.5)
			await process_frame
		var k := _volley()
		counts.clear()
		tick.call("reset")
		var f := 0
		var calls := 0.0
		var prims := 0.0
		while f < 30:
			await process_frame
			f += 1
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var winding := foes.filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP).size()
		var names := counts.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return counts[a] > counts[b])
		var total := 0
		var parts := PackedStringArray()
		for c: String in names:
			total += counts[c]
			parts.append("%s %.1f" % [c, counts[c] / 30.0])
		print("[redraw] COST %s 난이도%d %d판 예고시작 %d(끝에도 %d) draw/틀 %.1f | 그리기 호출 %.1f 도형 %.0f 노드 %d | %s | %s" % [stage, level, round, k, winding, total / 30.0,
			calls / 30.0, prims / 30.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			tick.call("line"), ", ".join(parts.slice(0, 8))])
		await _frames(40)
	tick.queue_free()


func _shot() -> Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _diff(a: Image, b: Image) -> Vector2i:  # (다른 픽셀 수, 가장 큰 차이)
	var x := a.get_data()
	var y := b.get_data()
	if x == y:
		return Vector2i.ZERO
	var step := x.size() / (a.get_width() * a.get_height())
	var n := 0
	var most := 0
	for i in range(0, x.size(), step):
		var d := maxi(absi(x[i] - y[i]), maxi(absi(x[i + 1] - y[i + 1]), absi(x[i + 2] - y[i + 2])))
		n += int(d > 0)
		most = maxi(most, d)
	return Vector2i(n, most)


func _redraw_all() -> void:
	for e in foes:
		if not is_instance_valid(e):
			continue
		if e.attack.state != EnemyAttack.State.RECOVER and e._stun_left <= 0.0:  # 소용돌이·기절 고리는 실제 시계로 돌아 멈춘 틀에서도 달라진다
			e.queue_redraw()
		var rim := e.get_node_or_null(^"TelegraphRim") as Node2D
		if rim:
			rim.queue_redraw()
			(rim.get("fill_top") as Node2D).queue_redraw()


func _pixel(stage: String, level: int, out: String) -> void:
	var worst := {"대조": Vector2i.ZERO, "모두 다시": Vector2i.ZERO, "예전 길": Vector2i.ZERO}
	var bad := {"대조": 0, "모두 다시": 0, "예전 길": 0}
	var states := {}
	for s in 24:
		for e in foes:
			if is_instance_valid(e) and s % 3 == 0:
				e.attack._cooldown = 0.0
		if s % 3 == 0:
			_volley()
		await _frames(11 + s % 4)
		paused = true
		Engine.time_scale = 0.0
		for e in foes:
			var st := "%d%s" % [e.attack.state, "숨" if EnemyLeap.is_hidden(e) else ""]
			states[st] = int(states.get(st, 0)) + 1
		var a: Image = await _shot()
		var c: Image = await _shot()
		_redraw_all()
		var b: Image = await _shot()
		var floors := {}
		for e in foes:
			var f: Variant = e.get("tell_floor")
			if f != null and e.attack.state != EnemyAttack.State.RECOVER and e._stun_left <= 0.0:
				floors[e] = f
				(f as Node2D).visible = false
				e.set("tell_floor", null)
		_redraw_all()
		var o: Image = await _shot()
		for e: Enemy in floors:
			e.set("tell_floor", floors[e])
			(floors[e] as Node2D).visible = true
			e.queue_redraw()
		for row: Array in [["대조", c], ["모두 다시", b], ["예전 길", o]]:
			var d := _diff(a, row[1])
			if d.x > 0:
				bad[row[0]] += 1
				if d.x > (worst[row[0]] as Vector2i).x:
					worst[row[0]] = d
					a.save_png("%s_%s_%d_a.png" % [out, stage, level])
					(row[1] as Image).save_png("%s_%s_%d_%s.png" % [out, stage, level, {"대조": "c", "모두 다시": "b", "예전 길": "o"}[row[0]]])
		if s == 7:
			a.save_png("%s_%s_%d_look.png" % [out, stage, level])
		Engine.time_scale = 1.0
		paused = false
	print("[redraw] PIXEL %s 난이도%d 24틀 상태 %s 층 %s 다른 틀 %s 가장 큰(픽셀, 차이) %s" % [stage, level, states, foes[0].get("tell_floor") != null, bad, worst])
