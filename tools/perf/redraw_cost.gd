extends SceneTree
## 매 틀 다시 그리기 비용과 픽셀 같음 (끊김 12-29, fix/redraw-less-37). 졸병 n명이 같은 틱에 함께 예고한다.
## cost: 그 예고 동안 한 틀의 _draw 횟수(클래스별)와 스크립트 시간(물리 + 처리 + 그리기 부름). 옛 판·새 판에 똑같이 돌려 견준다.
## pixel: 멈춘 같은 틀을 (1) 지금 그대로 (2) 모두 억지로 다시 (3) 졸병 채움 층을 떼고 예전 길로 — 세 장이 같은지. 대조 = 아무것도 안 한 두 장.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/perf/redraw_cost.gd -- <OUT> <cost|pixel> <무대> [난이도 0~2] [n]

const Tick := preload("res://tools/perf/redraw_cost_tick.gd")
const OWNER := {"yodong_402": &"gwanggaeto", "manchuria_395": &"gwanggaeto", "chochungdo": &"shin_saimdang", "myeongnyang_1597": &"yi_sun_sin"}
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
	for stage in stages:
		seed(7)
		# 전장마다 새 빈 설정 파일 (장면을 열 때 저장된 stage_id가 고른 전장을 덮는다)
		GameSettings.settings_path = OS.get_user_data_dir() + "/redraw_%s_%d.cfg" % [stage, OS.get_process_id()]
		DirAccess.remove_absolute(GameSettings.settings_path)
		main = await ShotStage.open(self, StringName(stage), OWNER.get(stage, &"yi_sun_sin"))
		player = main.get_node("Player") as Player
		player.grant_invulnerability(9999.0)
		await _frames(230)
		var here := String((main.get_node("Arena") as Arena).theme.id)
		print("[redraw] 깔린 전장 %s (부른 것 %s, run_stage_id %s, 설정 %s, 고름 %s, 영웅 %s)" % [here, stage, main.call("run_stage_id"), GameSettings.stage_id, GameSettings.stage_picked, player.hero.id])
		if here != stage:
			push_error("다른 전장이 깔렸다: %s" % here)
			quit(1)
			return
		_spawn(stage, n, level, mode == "pixel")
		await _frames(60)
		if mode == "cost":
			await _cost(stage, level)
		elif mode == "micro":
			await _micro(stage)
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


## 이 기계의 빠르기 (늘 같은 셈의 ms, 여러 번 가운데 가장 빠른 것): 다른 러너에서 잰 시간은 이것으로 나눠 견준다.
func _machine() -> float:
	var best := INF
	for k in 7:
		var t0 := Time.get_ticks_usec()
		var x := Vector2.ONE
		var d := {}
		for i in 20000:
			x = x.rotated(0.01) + Vector2(sin(x.x), i % 3)
			d[i % 64] = x
		best = minf(best, (Time.get_ticks_usec() - t0) / 1000.0)
	return best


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
		print("[redraw] COST %s 난이도%d %d판 기계 %.2f 예고시작 %d(끝에도 %d) draw/틀 %.1f | 그리기 호출 %.1f 도형 %.0f 노드 %d | %s | %s" % [stage, level, round, _machine(), k, winding, total / 30.0,
			calls / 30.0, prims / 30.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			tick.call("line"), ", ".join(parts.slice(0, 8))])
		await _frames(40)
	tick.queue_free()


## 부름 하나의 값 (µs, 한 기계 안에서): 기계 빠르기와 상관없이 무엇이 비싼지 가른다.
func _micro(stage: String) -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_volley()
	await _frames(15)
	var es := foes.filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP)
	var rim := func(e: Enemy) -> TelegraphRim: return e.get_node(^"TelegraphRim") as TelegraphRim
	var calls := {
		"빈 부름": func(_e: Enemy) -> void: pass,
		"rim._process": func(e: Enemy) -> void: rim.call(e)._process(0.016),
		"rim._rank": func(e: Enemy) -> void: rim.call(e)._rank(),
		"rim._same_rim": func(e: Enemy) -> void: if rim.call(e).has_method("_same_rim"): rim.call(e).call("_same_rim", 0),
		"TellOwnBody.update": func(e: Enemy) -> void: TellOwnBody.update(e, rim.call(e), rim.call(e).fill_top),
		"TellFirst.near": func(e: Enemy) -> void: TellFirst.near(e),
		"TellFirst.alpha": func(e: Enemy) -> void: TellFirst.alpha(e),
		"Overlap.quiet": func(e: Enemy) -> void: TelegraphOverlap.quiet(e),
		"fill_on_top": func(e: Enemy) -> void: EnemyArt.fill_on_top(e),
		"look": func(e: Enemy) -> void: EnemySprite.look(e),
		"AirLook.shadow": func(e: Enemy) -> void: AirLook.shadow(e),
	}
	var tf: Script = load("res://scripts/combat/tell_floor.gd") if ResourceLoader.exists("res://scripts/combat/tell_floor.gd") else null
	if tf:
		calls["TellFloor.touch"] = func(e: Enemy) -> void: tf.call("touch", e)
	var line := PackedStringArray()
	for k: String in calls:
		var f: Callable = calls[k]
		var t0 := Time.get_ticks_usec()
		for i in 100:
			for e: Enemy in es:
				f.call(e)
		line.append("%s %.2f" % [k, float(Time.get_ticks_usec() - t0) / (100.0 * es.size())])
	print("[redraw] MICRO %s %d명 us: %s" % [stage, es.size(), ", ".join(line)])
	var box := {"us": 0.0}
	var n := Node2D.new()
	main.add_child(n)
	var paint := {
		"몸 전체": func(e: Enemy) -> void: EnemyArt.draw(e); EnemyNameTag.draw(e); EnemyStatusArt.draw(e, false, false),
		"테": func(e: Enemy) -> void: EnemyArt.telegraph_part(e, n, EnemyArt.RIM),
		"채움": func(e: Enemy) -> void: EnemyArt.telegraph_part(e, n, EnemyArt.FILL),
	}
	for k: String in paint:
		var f: Callable = paint[k]
		for e: Enemy in es:
			var one := func() -> void:
				var t0 := Time.get_ticks_usec()
				for i in 20:
					f.call(e)
				box.us += Time.get_ticks_usec() - t0
			var at: CanvasItem = e if k == "몸 전체" else n
			at.draw.connect(one, CONNECT_ONE_SHOT)
			at.queue_redraw()
			await process_frame
			await process_frame
		print("[redraw] MICRO %s 그리기 %s %.2f us" % [stage, k, box.us / (20.0 * es.size())])
		box.us = 0.0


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
		if e.attack.state != EnemyAttack.State.RECOVER and e._stun_left <= 0.0:  # 소용돌이·기절 고리는 실제 시계로 돈다. 공격이 끝난 몸(READY)도 본다: 7a9c41bf까지는 여기에 소용돌이 조각이 남았다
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
		await RenderingServer.frame_post_draw  # 물리·처리·그리기가 다 끝난 틀에서 멈춘다 (process_frame은 처리 앞이라 테가 한 틱 늦다)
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
