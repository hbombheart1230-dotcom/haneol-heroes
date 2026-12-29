extends SceneTree
## 방패병이 든 물결 영상 (12-29 방패 무리 전/후, 두 판 모두 도는 도구). 영웅은 서서 저절로 치고, 체력은 채운다.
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
	var dir := out + "/" + w[0]
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%s.cfg" % [OS.get_process_id(), w[0]]
	seed(11)
	DifficultyList.get_default().all_open = true
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, StringName(w[0]), StringName(w[1]), 11)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.rng.seed = 11
	sp.difficulty_mode = ["normal", "hard", "hell"].find(mode)
	var p := main.get_node("Player") as Player
	p.health.max = 99999
	sp.active = true
	sp.waves.index = int(w[2]) - 2
	sp.waves.phase = WaveRunner.Phase.GAP
	sp.waves._timer = 0.1
	var tally := HideTally.new()
	var n := -1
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
			if f % 20 == 0 and not came and not live.is_empty() and sp.waves.index == int(w[2]) - 1:
				live[0].health.kill()
			if f % 300 == 0:
				print("SF wait f=%d phase=%d index=%d live=%d came=%s paused=%s" % [f, sp.waves.phase, sp.waves.index, live.size(), came, paused])
			continue
		tally.tick(self, p)
		if n % 2 == 0:
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [dir, n / 2], 0.85)
		n += 1
		if n >= int(secs * 60.0):
			break
	print("SF ", w[0], " mode ", sp.difficulty_mode, " ", tally.line(mode))
	main.queue_free()
	for i in 10:
		await process_frame
