extends SceneTree
## 부르기 기술 전/후: <출력> <무대> <영웅> <중장> <부르기 자료> <전에 부르던 적> → old.mp4, new.mp4
var p: Player
var main: Node
var home := Vector2.ZERO


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	SkillGrowthData.mode = 0
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 240:
		await _tick()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.health.max = 999999
	sp.active = false
	sp.difficulty_mode = 1
	p.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(empty)
	home = p.global_position
	for tag: String in ["old", "new"]:
		var q := (load("res://data/enemies/draw/%s.tres" % a[4]) as EnemyAttackData).duplicate() as EnemyAttackData
		if tag == "old":
			q.spawn_on_strike = load("res://data/enemies/%s.tres" % a[5])
		var d := (load("res://data/enemies/%s.tres" % a[3]) as EnemyData).duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, home + Vector2(90, -260), Callable(), true)
		e.health.max = 999999
		e.health.current = 999999
		for i in 60:
			e.attack.hold(0.3)
			await _tick()
		e.attack.cancel()
		e.attack.data = q
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, p)
		EnemyActions.on_windup(e)
		var dir := "%s/%s" % [a[0], tag]
		DirAccess.make_dir_recursive_absolute(dir)
		for i in 210:
			if e.attack.state == EnemyAttack.State.READY:
				e.attack.hold(0.3)
			await _tick()
			if i % 2 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [dir, i / 2], 0.92)
			if i % 30 == 0:
				var who: Array = []
				for o in get_nodes_in_group("enemies"):
					if o is Enemy:
						who.append("%s%s" % [o.data.id, Vector2i(o.global_position - home)])
				print("[call] %s %d %d %s" % [tag, i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ".join(who)])
		OS.execute("ffmpeg", ["-v", "error", "-y", "-framerate", "30", "-i", dir + "/f_%03d.jpg", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p", "%s/%s.mp4" % [a[0], tag]])
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)
		for o in get_nodes_in_group("enemies"):
			o.queue_free()
		for i in 60:
			await _tick()
	quit()


func _tick() -> void:
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	if p:
		p.global_position = home
		p.health.current = p.health.max
	await process_frame
