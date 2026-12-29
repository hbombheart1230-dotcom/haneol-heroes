extends SceneTree
## 방패병이 든 물결 영상 (12-29 방패 무리 전/후, 두 판 모두 도는 도구). 영웅은 서서 저절로 치고, 체력은 채운다.
## 물결 뒤에 :go를 붙이면 4초 뒤부터 가까운 벽 앞으로 걸어가 싸운다 (막힘·무너짐·메움).
## -- <출력> <초> <난이도 normal|hard|hell> <무대:영웅:물결> …   첫 방패병이 화면에 든 때부터 30틀로 찍는다: <출력>/<무대>/f_000.jpg


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for w in a.slice(3):
		await _film(a[0], float(a[1]), a[2], w.split(":"))
	print("SF done")
	quit()


func _film(out: String, secs: float, mode: String, w: PackedStringArray) -> void:
	var dir := "%s/%s_%s_%s" % [out, w[0], mode, w[2]]
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%s.cfg" % [OS.get_process_id(), w[0]]
	seed(11)
	DifficultyList.get_default().all_open = true
	var scene := load("res://scenes/main.tscn") as PackedScene  # 쥐고 있는 동안 판 설정은 한 벌: 아직 안 열린 난이도도 그 단계로 (fg_rider_clip과 같은 길)
	var first := scene.instantiate()
	first.run_config.difficulty_level = DifficultyList.get_default().level_of(StringName(mode))
	first.free()
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, StringName(w[0]), StringName(w[1]), 11)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.rng.seed = 11
	var p := main.get_node("Player") as Player
	p.health.max = 99999
	sp.active = true
	if w[2].begins_with("boss"):  # 대장전: 방패병 둘을 대장 곁에 놓는다 (boss:방패병 id)
		sp.waves.phase = WaveRunner.Phase.BOSS
		sp.spawn_boss()
		for i in 300:
			await process_frame
			p.health.current = p.health.max
		var at := p.global_position + Vector2(0, -330)
		for x in get_nodes_in_group(Enemy.GROUP):
			if (x as Enemy).data.is_boss:
				at = x.global_position
		for k: float in [-150.0, 150.0]:
			sp.spawn_at(load("res://data/enemies/%s.tres" % w[3]), at + Vector2(k, 20))
	else:
		sp.waves._start(int(w[2]) - 1)  # 바로 시작 (구역 넘기 ZoneHop이 숨 고르기를 붙든다)
	var tally := HideTally.new()
	var n := -1
	var were := {}
	for f in 3600:
		await process_frame
		p.health.current = p.health.max
		if main.is_choosing():
			main.seal_choice.pick(0)
			continue
		if n < 0:
			for x in get_nodes_in_group(Enemy.GROUP):
				var e := x as Enemy
				if e.data and e.data.behaviour and e.data.behaviour.blocks_dash and e.global_position.distance_to(p.global_position) < 560.0:
					n = 0
		if n < 0:  # 방패병은 물결 뒤쪽에 나온다: 서 있는 영웅 대신 앞 무리를 넘긴다 (방패병이 나오면 그만)
			var live: Array = get_nodes_in_group(Enemy.GROUP).filter(func(x: Node) -> bool: return x is Enemy and not x.health.is_dead())
			var came := live.any(func(x: Enemy) -> bool: return x.data.behaviour and x.data.behaviour.blocks_dash)
			if f % 20 == 0 and not came and not live.is_empty() and not w[2].begins_with("boss"):
				live[0].health.kill()
			if f % 300 == 0:
				print("SF wait f=%d phase=%d index=%d live=%d came=%s paused=%s" % [f, sp.waves.phase, sp.waves.index, live.size(), came, paused])
			continue
		tally.tick(self, p)
		for x in get_nodes_in_group(Enemy.GROUP):  # 언제 무너졌는지 (영상의 초)
			var s := x as Enemy
			var down := ShieldGrunt.active(s) and ShieldGrunt.is_down(s, EnemyAttack.now_sec())
			if down and not were.get(s, false):
				print("SF fall %.2f at %s" % [n / 60.0, s.global_position - p.global_position])
			were[s] = down
		if w.size() > 3 and w[3] == "go":
			p.set_move_input(_to_wall(p) if n > 240 else Vector2.ZERO)
		if n % 2 == 0:
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [dir, n / 2], 0.85)
		n += 1
		if n >= int(secs * 60.0):
			break
	print("SF ", w[0], " level ", sp.difficulty_mode, " ", tally.line(mode))
	main.queue_free()
	for i in 10:
		await process_frame


## 가장 가까운 벽의 앞 100px까지 걷는 쪽 (다 왔거나 벽이 없으면 0).
func _to_wall(p: Player) -> Vector2:
	var best := Vector2.INF
	for b: ShieldBand in ShieldBand.of.values():
		for s in b.shields:
			if is_instance_valid(s) and s.global_position.distance_to(p.global_position) < best.length():
				best = s.global_position - p.global_position
	return best.normalized() if best != Vector2.INF and best.length() > 100.0 else Vector2.ZERO
