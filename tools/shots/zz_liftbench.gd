extends SceneTree
## 막 위로 올리기(StrikeLift)의 맞는 틀 비용: 조각이 가득 찬 층 + 켜진 대장 터짐 여덟. 38 = 치는 그림을 그리는 시간뿐 (before·after가 없음).

func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(11)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 90:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var e: Enemy = sp.spawn_at(load("res://data/enemies/waegun_commander.tres"), player.global_position + Vector2(0, -140), Callable(), true)
	for i in 30:
		await process_frame
	e.set_physics_process(false)
	for d: EnemyAttackData in e.data.patterns:
		if BossElementFx.move_id(d) == "부채바람 세 자락":
			e.attack.data = d
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	var lines := ["stage hansan, layers %d" % StrikeLead.layers().size()]
	for burst in [0, 8]:
		var made := 0
		if burst > 0:
			for f in DirAccess.get_files_at("res://data/vfx/hit"):
				var h := load("res://data/vfx/hit/" + f.trim_suffix(".remap")) as BossHitData
				if h and made < burst and BossHitFx.play(h, player.global_position, 90.0, 0.0, e):
					made += 1
			await process_frame
		for full in [false, true]:
			var t := {"draw": [], "old_before": [], "old_after": [], "old_hits": [], "new_before": [], "new_after": [], "new_hits": []}
			var pieces := 0
			for i in 400:
				var old := i % 2 == 0
				pieces = _fill(full)
				var kids := Feedback.instance.fx.get_children()
				var a := Time.get_ticks_usec()
				var was: Dictionary = StrikeLiftOld.before(e) if old else StrikeLift.before(e)
				var b := Time.get_ticks_usec()
				EnemyAttackFx.strike(e)
				for l in StrikeLead.layers():
					l._items.append(_item())
					l._items.pop_front()
				var c := Time.get_ticks_usec()
				var got: Dictionary = StrikeLiftOld.after(e, was) if old else StrikeLift.after(e, was)
				var d := Time.get_ticks_usec()
				if old: StrikeLiftOld._hits(e)
				else: StrikeLift._hits(e)
				var h := Time.get_ticks_usec()
				var k := "old" if old else "new"
				t["draw"].append(c - b); t[k + "_before"].append(b - a); t[k + "_after"].append(d - c); t[k + "_hits"].append(h - d)
				if i < 2:
					lines.append("  found %s nodes %d items %d" % [k, got["nodes"].size(), got["items"].size()])
				for n in Feedback.instance.fx.get_children():
					if not kids.has(n):
						n.free()
			lines.append("full %s bursts %d pieces %d" % [full, made, pieces])
			for k: String in t:
				t[k].sort()
				lines.append("  %s us median %d p95 %d max %d" % [k, t[k][t[k].size() / 2], t[k][int(t[k].size() * 0.95)], t[k][-1]])
	DirAccess.make_dir_recursive_absolute(out)
	var fa := FileAccess.open(out.path_join("lift.txt"), FileAccess.WRITE)
	for l in lines:
		print("LIFTBENCH ", l)
		if fa: fa.store_line(l)
	quit()


func _item() -> Dictionary:
	return {"data": null, "pos": Vector2.ZERO, "aim": 0.0, "rot": 0.0, "spin": 0.0, "size": 1.0, "t": 0.0, "life": 9.0, "bright": 1.0, "grow": 1.0, "glow_k": 1.0, "glow": 0.0, "shape": 0.0}


func _fill(full: bool) -> int:
	var n := 0
	for l in StrikeLead.layers():
		var caps := [24, 12, 6]
		var lists := StrikeLift._lists(l)
		for k in 3:
			lists[k].clear()
			for i in (caps[k] if full else 2):
				lists[k].append(_item())
			n += lists[k].size()
	return n
