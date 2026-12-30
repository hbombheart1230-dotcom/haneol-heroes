extends SceneTree
## 졸병에게 맞는 순간: 한 명씩, 그리고 떼로. -- <out> <무대> <영웅> <id+id+…>
var out := ""
var main: Node
var sp: EnemySpawner
var p: Player
var rows: Array = []
var hurts := 0

func _initialize() -> void:
	GameTime.film_ms = 0
	process_frame.connect(func() -> void:
		GameTime.film_ms = 100000 + int(Engine.get_process_frames() * 1000 / 60)
		HeroHitFlash.fake_ms = GameTime.film_ms)
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out + "/pic")
	Engine.max_physics_steps_per_frame = 1
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(7)
	VfxRng.seed_for_test(7)
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	current_scene = main
	for i in 260:
		await process_frame
	EnemyAttack.clock = func() -> float: return GameTime.film_ms / 1000.0
	sp = main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.health.max = 999999
	p.health.current = 999999
	p.hurt.connect(func(_n: int) -> void: hurts += 1)
	for k in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(k)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var none: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(none)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	var home := p.global_position
	var ids := Array(a[3].split("+"))
	for id: String in ids:
		for at: Vector2 in [Vector2(60, -190), Vector2(170, 110)]:
			await _clear(home)
			_foe(id, home + at)
			await _watch("one_" + id, 420, 2)
	await _clear(home)
	for i in 14:
		_foe(ids[i % ids.size()], home + Vector2.from_angle(TAU * i / 14.0) * (190.0 + 45.0 * (i % 3)))
	await _watch("many", 900, 14)
	var f := FileAccess.open(out + "/j.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()
	EnemyAttack.clock = Callable()
	print("[done] %d" % rows.size())
	quit()

func _foe(id: String, at: Vector2) -> void:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at, Callable(), true)
	e.health.max = 999999
	e.health.current = 999999

func _clear(home: Vector2) -> void:
	for c in sp.get_children():
		if c is Enemy or c is SpawnWarning:
			c.queue_free()
	for i in 50:
		await process_frame
	ShotStage.move_hero(main, home)
	for i in 10:
		await process_frame

func _watch(tag: String, frames: int, most: int) -> void:
	var seen := hurts
	var got := 0
	var since := 99
	for i in frames:
		await RenderingServer.frame_post_draw
		since += 1
		if hurts != seen:
			since = 0 if since > 5 or got == 0 else since
			if since == 0:
				got += 1
			seen = hurts
		if got > most:
			return
		if since <= 13:
			var l := PaintFlashLayer.shared()
			rows.append({"tag": tag, "hit": got, "k": since, "frame": i, "hurts": hurts,
				"dc": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				"front": l.live_on(3) if PaintFlashLayer.Layer.size() > 3 else -1})
			if since in [0, 1, 4, 8]:
				root.get_texture().get_image().save_jpg("%s/pic/%s_%02d_%d.jpg" % [out, tag, got, since], 0.93)
