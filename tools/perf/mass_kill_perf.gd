extends SceneTree
## 몰아 죽이기·우두머리 등장 띠 끊김 재기 (시험판 11 사용자 짚음, 2026-12-02): 실제 main 장면에서
##  1) 잡몹 N마리(5·10·15)를 한 프레임에 함께 죽이고, 죽이는 호출 자체(동기)와 그 뒤 프레임들의 최대 ms를 잰다.
##     원인 나누기: full / no_killfx (시체 날리기·죽음 모양 끔) / no_feedback (Feedback 전부 끔).
##  2) 우두머리 등장(spawner.spawn_boss: 이름 띠·음악 바꿈·영웅 말·생성)의 호출 시간과 그 뒤 프레임 최대 ms.
## 차례마다 두 번 (첫 사용 / 두 번째). 창 없이도 돈다 (--headless면 스크립트 쪽만, 그리기는 창 모드로 따로).
##   godot [--headless] --path . --resolution 720x1280 -s res://tools/perf/mass_kill_perf.gd -- [무대 id] [영웅 id]
## 결과 줄: MASSKILL <변형> n=<N> round=<1|2> call_ms <ms> max_ms <ms> at <프레임> render_ms <ms> frees <해제 수>
##         BOSSIN round=<1|2> call_ms <ms> max_ms <ms> at <프레임> render_ms <ms>

const FRAMES := 60
const Live3DSwitchProbe := preload("res://scripts/art/live3d/live3d_switch.gd")
const LiveLib := preload("res://scripts/art/live3d/live3d_library.gd")
const LiveTree := preload("res://scripts/art/live3d/live3d_tree.gd")

var main: Node
var player: Player
var spawner: EnemySpawner
var trash: EnemyData
var _frees := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := StringName(args[0] if args.size() > 0 else "hansan_1592")
	var hero := args[1] if args.size() > 1 else "yi_sun_sin"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = StringName(hero)
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS  # 물결은 멈추고 손으로 채운다
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	trash = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	await _frames(200)  # 무대 제목 띠
	player.grant_invulnerability(9999.0)
	node_removed.connect(func(_n: Node) -> void: _frees += 1)
	for variant in ["full", "no_killfx", "no_feedback"]:
		for n in [5, 10, 15]:
			for round in [1, 2]:
				await _mass_kill(variant, n, round)
	for round in [1, 2]:
		await _boss_in(round)
	for round in [1, 2]:
		await _boss_parts(round)
	for round in [1, 2]:
		await _boss_3d(round)
	print("MASSKILL DONE")
	quit()


func _mass_kill(variant: String, n: int, round: int) -> void:
	_clear_enemies()
	await _frames(20)
	var list: Array[Enemy] = []
	for i in n:
		var e := spawner.spawn_at(trash, player.global_position + Vector2.from_angle(TAU * i / n) * (140.0 + 20.0 * (i % 3)))
		if e:
			list.append(e)
	await _frames(30)
	var f := Feedback.instance
	var kfx: Variant = f.kill_fx if f else null
	if variant == "no_killfx" and f:
		f.kill_fx = null
	elif variant == "no_feedback":
		Feedback.instance = null
	_frees = 0
	var t0 := Time.get_ticks_usec()
	for e in list:
		if is_instance_valid(e) and not e.health.is_dead():
			e.health.damage(99999)
	var call_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var r := await _record()
	if f:
		Feedback.instance = f
		f.kill_fx = kfx
	print("MASSKILL %s n=%d round=%d call_ms %.1f max_ms %.1f at %d render_ms %.1f frees %d" % [variant, n, round, call_ms,
		r[0], r[1], r[2], _frees])
	await _frames(90)  # 시체·먹이 다 빠지게


func _boss_in(round: int) -> void:
	_clear_enemies()
	await _frames(30)
	spawner.boss_spawned_once = false  # 두 번째 차례도 띄우게
	var t0 := Time.get_ticks_usec()
	var b := spawner.spawn_boss()
	var call_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var r := await _record()
	print("BOSSIN round=%d call_ms %.1f max_ms %.1f at %d render_ms %.1f" % [round, call_ms, r[0], r[1], r[2]])
	await _frames(200)  # 띠가 다 빠지게
	if is_instance_valid(b):
		b.queue_free()


## 우두머리 등장을 조각마다 잰다: 생성(spawn_at) · 연출 붙이기(BossStaging.attach) · boss_spawned 듣는 쪽 하나씩.
func _boss_parts(round: int) -> void:
	_clear_enemies()
	await _frames(30)
	var t0 := Time.get_ticks_usec()
	var b := spawner.spawn_at(spawner.boss_data, spawner.boss_point)
	var t1 := Time.get_ticks_usec()
	BossStaging.attach(spawner, b)
	var t2 := Time.get_ticks_usec()
	var parts := "spawn_at %.1f attach %.1f" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0]
	for c in spawner.boss_spawned.get_connections():
		var cb: Callable = c["callable"]
		var a := Time.get_ticks_usec()
		cb.call(b)
		parts += " | %s.%s %.1f" % [str((cb.get_object() as Node).name) if cb.get_object() is Node else "?", cb.get_method(), (Time.get_ticks_usec() - a) / 1000.0]
	print("BOSSPART round=%d %s" % [round, parts])
	await _frames(200)
	if is_instance_valid(b):
		b.queue_free()


## 3D 우두머리 리그 조각: 모델 만들기(load_model) · 리그 setup 전체 · AnimationTree 만들기 · 3D 끄고 spawn_at.
func _boss_3d(round: int) -> void:
	_clear_enemies()
	await _frames(30)
	var d := EnemySprite3D.live_data(spawner.boss_data)
	if d == null:
		print("BOSS3D round=%d no live3d data" % round)
		return
	var rig_script := load(EnemySprite3D.RIG_SCRIPT) as GDScript
	var c0 := Time.get_ticks_usec()
	var cached := ResourceLoader.has_cached(d.model_path)
	var ps := load(d.model_path) as PackedScene
	var c1 := Time.get_ticks_usec()
	var inst := ps.instantiate()
	var c2 := Time.get_ticks_usec()
	inst.free()
	print("BOSSLOAD round=%d cached_before %s load %.1f instantiate %.1f" % [round, cached, (c1 - c0) / 1000.0, (c2 - c1) / 1000.0])
	ps = null
	var t0 := Time.get_ticks_usec()
	var m: Node3D = rig_script.call("load_model", d.model_path)
	var t1 := Time.get_ticks_usec()
	var rig: Node = rig_script.new()
	root.add_child(rig)
	rig.setup(d, EnemySprite3D.durations(spawner.boss_data.sprite_sheet, d), m)
	var t2 := Time.get_ticks_usec()
	var m2: Node3D = rig_script.call("load_model", d.model_path)
	var holder := Node3D.new()
	root.add_child(holder)
	holder.add_child(m2)
	var lib: AnimationLibrary = LiveLib.get_or_build(d, m2, {})
	var t3 := Time.get_ticks_usec()
	LiveTree.build(m2, d, lib)
	var t4 := Time.get_ticks_usec()
	ProjectSettings.set_setting(Live3DSwitchProbe.SETTING, false)
	var b := spawner.spawn_at(spawner.boss_data, spawner.boss_point)
	var t5 := Time.get_ticks_usec()
	ProjectSettings.set_setting(Live3DSwitchProbe.SETTING, true)
	print("BOSS3D round=%d load_model %.1f rig_setup %.1f tree_build %.1f spawn_at_2d %.1f" % [round, (t1 - t0) / 1000.0,
		(t2 - t1) / 1000.0, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0])
	await _frames(30)
	rig.queue_free()
	holder.queue_free()
	if is_instance_valid(b):
		b.queue_free()


## 다음 FRAMES프레임의 [최대 ms, 그 프레임 번호, 그 프레임 그리기 CPU ms].
func _record() -> Array:
	var worst := 0.0
	var at := 0
	var proc := 0.0
	for i in FRAMES:
		var b := Time.get_ticks_usec()
		await process_frame
		var ms := (Time.get_ticks_usec() - b) / 1000.0
		if ms > worst:
			worst = ms
			at = i
			proc = RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
	return [worst, at, proc]


func _clear_enemies() -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
