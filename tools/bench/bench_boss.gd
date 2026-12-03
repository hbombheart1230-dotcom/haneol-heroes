class_name BenchBoss
extends SceneTree
## 폰 측정용: 경복궁 우두머리 곁에 적이 몰리는 장면만 되풀이 (2026-12-03 S20 느린 프레임이 몰린 장면). 게임에는 안 들어간다.
## 우두머리 + 잡몹 12, 영웅(세종, 무적)이 기술을 계속 쓰고, 4초에 우두머리가 대형 둘을 부른다
## (BossCalls.call_out: 게임과 같은 부르기 줄을 지난다). 부른 뒤 7초의 프레임을 BenchSplit으로 잰다.
## 씨앗마다 REPS번. user://bench/rNN_s<씨앗>_split.csv, 끝나면 done.

const OUT := "user://bench"
const SEEDS := [23, 41, 7]
const REPS := 3
const SETUP_MS := 4000
const RECORD_MS := 7000

var _split: BenchSplit
var _main: Node
var _record := false
var _last := 0
var _t := 0.0
var _max_alive := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	for i in 10:
		await process_frame
	DirAccess.make_dir_recursive_absolute(OUT)
	for old in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute(OUT.path_join(old))
	GameSettings.settings_path = "user://bench_scene_settings.cfg"
	_split = BenchSplit.new(self)  # 장면보다 먼저
	process_frame.connect(_tick)
	print("[bench] boss start debug_build=%s" % OS.is_debug_build())
	var n := 0
	for rep in REPS:
		for s: int in SEEDS:
			n += 1
			await _one(n, s)
	var done := FileAccess.open(OUT.path_join("done"), FileAccess.WRITE)
	done.store_string(str(n))
	done.close()
	print("[bench] done %d" % n)


func _one(n: int, seed_n: int) -> void:
	seed(seed_n)
	_main = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var sp := _main.get_node("EnemySpawner") as EnemySpawner
	var player := _main.get_node("Player") as Player
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	sp.rng.seed = seed_n
	for i in 90:
		await process_frame
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var boss := sp.spawn_boss()
	boss.global_position = player.global_position + Vector2(0, -260)
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var trash: Array = []
	for w: WaveData in sp.waves.data.waves:
		for e in w.enemies:
			if e and not e.is_boss and not e.is_elite and not trash.has(e):
				trash.append(e)
	for i in 12:
		sp.warn_spawn(trash[i % trash.size()], player.global_position + Vector2.from_angle(i * TAU / 12.0) * 300.0, false, i * 0.1)
	_split.reset()
	_t = 0.0
	_max_alive = 0
	var start := Time.get_ticks_msec()
	var next_cast := 0
	var called := false
	while true:
		await process_frame
		var now := Time.get_ticks_msec() - start
		if now >= SETUP_MS + RECORD_MS:
			break
		boss.health.heal(boss.health.max)
		if caster and now >= next_cast:
			caster.cast(SkillCaster.Slot.TAP if (next_cast / 900) % 2 == 0 else SkillCaster.Slot.DASH)
			next_cast += 900
		if not called and now >= SETUP_MS:
			called = true
			_record = true
			var who := weakref(boss)
			BossCalls.call_out(sp, sp.waves.data, 2, func() -> Enemy: return who.get_ref() as Enemy)
	_record = false
	var head := "stage=boss_crowd run=%d seed=%d max_alive=%d device=%s" % [n, seed_n, _max_alive, OS.get_model_name().replace(" ", "_")]
	_split.write(OUT.path_join("r%02d_s%d_frames.csv" % [n, seed_n]), head)
	print("[bench] %s calls=%s ring=%d rows=%d" % [head, str(sp.formation_counts), sp.waves.data.call_formation.count, _split.rows.size()])
	_main.queue_free()
	for i in 30:
		await process_frame


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0 if _last > 0 else 0.0
	var sp := _main.get_node_or_null("EnemySpawner") as EnemySpawner if is_instance_valid(_main) else null
	var alive := sp.alive_count() if sp else 0
	if _record:
		_t += ms / 1000.0
		_max_alive = maxi(_max_alive, alive)
	_split.cut(_record and _last > 0, _t + 2.01, ms, alive, 0, 0, true)
	_last = now
