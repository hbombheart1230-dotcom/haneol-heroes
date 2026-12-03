extends SceneTree
## 경복궁 우두머리 싸움에서 적이 한꺼번에 몰리는 장면 재현 (S20 2026-12-03 느린 프레임 19/26이 여기). 재기 전용.
## godot --path . --resolution 360x800 --disable-vsync -s tools/perf/boss_crowd_perf.gd -- <burst|split|single> <씨앗> <out 폴더>
## burst = 지금처럼 진형 둘(8+8)을 같은 순간 / split = 두 번째를 1.5초 뒤 / single = 진형 하나만.

var _split: BenchSplit
var _main: Node
var _t := 0.0
var _last := 0
var _record := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0]
	var seed_n := int(a[1])
	var out: String = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(seed_n)
	_split = BenchSplit.new(self)  # 장면보다 먼저: 나중에 붙으면 이미 선 노드의 그리기를 못 센다
	_main = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var sp := _main.get_node("EnemySpawner") as EnemySpawner
	var player := _main.get_node("Player") as Player
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	sp.rng.seed = seed_n
	for i in 120:
		await process_frame
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var boss := sp.spawn_boss()
	boss.global_position = player.global_position + Vector2(0, -260)
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var waves: WaveSetData = sp.waves.data
	var trash: Array = []
	var ring: FormationData = null
	for w: WaveData in waves.waves:
		for e in w.enemies:
			if e and not e.is_boss and not e.is_elite and not trash.has(e):
				trash.append(e)
		for f in w.formations:
			if f and f.count >= 8:
				ring = f
	for i in 12:  # 이미 둘레에 있는 잡몹
		sp.warn_spawn(trash[i % trash.size()], player.global_position + Vector2.from_angle(i * TAU / 12.0) * 300.0, false, i * 0.1)
	_split.reset()
	process_frame.connect(_tick)
	var start := Time.get_ticks_msec()
	var next_cast := 0
	var burst_done := 0
	while Time.get_ticks_msec() - start < 11000:
		await process_frame
		var now := Time.get_ticks_msec() - start
		boss.health.heal(boss.health.max)  # 재는 동안 죽지 않게
		if caster and now >= next_cast:
			caster.cast(SkillCaster.Slot.TAP if (next_cast / 900) % 2 == 0 else SkillCaster.Slot.DASH)
			next_cast += 900
		if burst_done == 0 and now >= 4000:
			_record = true
			FormationSpawn.spawn(sp, ring)
			if mode == "burst":
				FormationSpawn.spawn(sp, ring)
			burst_done = 1
		elif burst_done == 1 and now >= 5500:
			if mode == "split":
				FormationSpawn.spawn(sp, ring)
			burst_done = 2
	_split.write(out.path_join("%s_%d_frames.csv" % [mode, seed_n]), "stage=boss_crowd mode=%s seed=%d" % [mode, seed_n])
	print("[boss-crowd] %s seed %d ring %s x%d trash %d rows %d alive_end %d" % [mode, seed_n, ring.resource_path.get_file(), ring.count,
		trash.size(), _split.rows.size(), sp.alive_count()])
	quit()


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0 if _last > 0 else 0.0
	_t += ms / 1000.0 if _record else 0.0
	var sp := _main.get_node_or_null("EnemySpawner") as EnemySpawner
	_split.cut(_record and _last > 0, _t + 2.01, ms, sp.alive_count() if sp else 0, 0, 0, true)
	_last = now
