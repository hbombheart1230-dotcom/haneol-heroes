class_name CrowdBench
extends SceneTree
## (측정 가지 전용, 합치지 않음) 폰용: user://bench.cfg (mode=·rs=·every=)를 환경 변수로 옮기고, 결과를 user://bench/crowd.json + done에.
## 한산 3물결 무리를 실시간 3D로 그리면 얼마나 무거운가 (메인 12-13 a/b/c).
## godot --path . --resolution 720x1280 -s res://tools/perf/crowd_live3d.gd
## 환경: HH_L3D_MODE=a|b|c (a 지금 구운 시트, b 정예·중장병·중간만 3D, c 전부 3D), HH_L3D_RS=잡몹 render_scale (기본 1),
##       HH_L3D_EVERY=k (잡몹 3D 화면을 k프레임에 한 번만 다시 그림, 기본 1), HH_L3D_PROXY=3D 대역 (기본 my_vice_admiral: 한산 잡몹 3D가 아직 없어서).
## 결과 줄: CROWD {json}

const ROSTER := {"waegun_soldier": 14, "waegun_gunner": 8, "waegun_captain": 2, "waegun_heavy": 2, "waegun_drummer": 1}
const WARM := 90
const FRAMES := 600

var main: Node
var spawner: EnemySpawner
var player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	var cfg := FileAccess.get_file_as_string("user://bench.cfg")
	for line in cfg.split("\n"):
		var kv := line.strip_edges().split("=")
		if kv.size() == 2:
			OS.set_environment({"mode": "HH_L3D_MODE", "rs": "HH_L3D_RS", "every": "HH_L3D_EVERY"}.get(kv[0], "HH_X"), kv[1])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vram0 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.grant_invulnerability(99999.0)
	var vram_stage := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	var t_spawn := Time.get_ticks_usec()
	var b := spawner.spawn_boss()
	b.global_position = player.global_position + Vector2(0, -300)
	_tough(b)
	var i := 0
	for id: String in ROSTER:
		var d: EnemyData = load("res://data/enemies/%s.tres" % id)
		for k in int(ROSTER[id]):
			var at := player.global_position + Vector2.from_angle(TAU * i / 27.0) * (170.0 + 90.0 * (i % 3))
			_tough(spawner.spawn_at(d, at))
			i += 1
	var spawn_ms := (Time.get_ticks_usec() - t_spawn) / 1000.0
	var first := PackedFloat32Array()
	for f in 30:  # 첫 등장 끊김: 등장 뒤 30프레임의 가장 긴 프레임
		var t := Time.get_ticks_usec()
		await process_frame
		first.append((Time.get_ticks_usec() - t) / 1000.0)
	var every := maxi(int(OS.get_environment("HH_L3D_EVERY")), 1)
	var frame := PackedFloat32Array()
	var draws := 0.0
	var gpu_main := 0.0
	var gpu_sub := 0.0
	var cpu_sub := 0.0
	var vps: Array[RID] = []
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for c in spawner.get_children():
		if c is Enemy and EnemySprite3D.rig_of(c as Enemy) != null:
			var vp: SubViewport = EnemySprite3D.rig_of(c as Enemy).get("viewport")
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
			vps.append(vp.get_viewport_rid())
	var tick := 0
	for f in WARM + FRAMES:
		tick += 1
		if every > 1:
			_throttle(tick, every)
		var t := Time.get_ticks_usec()
		await process_frame
		if f < WARM:
			continue
		frame.append((Time.get_ticks_usec() - t) / 1000.0)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		gpu_main += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		for v in vps:
			gpu_sub += RenderingServer.viewport_get_measured_render_time_gpu(v)
			cpu_sub += RenderingServer.viewport_get_measured_render_time_cpu(v)
	var s := frame.duplicate()
	s.sort()
	var avg := 0.0
	for x in frame:
		avg += x
	var rigs := 0
	for c in spawner.get_children():
		if c is Enemy and EnemySprite3D.rig_of(c as Enemy) != null:
			rigs += 1
	var out := {"mode": OS.get_environment("HH_L3D_MODE"), "rs": OS.get_environment("HH_L3D_RS"), "every": every,
		"enemies": i + 1, "rigs3d": rigs, "avg_ms": snappedf(avg / FRAMES, 0.01), "p99_ms": snappedf(s[int(FRAMES * 0.99)], 0.01),
		"max_ms": snappedf(s[FRAMES - 1], 0.01), "draws": roundi(draws / FRAMES), "gpu_main_ms": snappedf(gpu_main / FRAMES, 0.01),
		"gpu_3d_ms": snappedf(gpu_sub / FRAMES, 0.01), "cpu_3d_ms": snappedf(cpu_sub / FRAMES, 0.01),
		"vram_stage_mib": snappedf((vram_stage - vram0) / 1048576.0, 0.1),
		"vram_crowd_mib": snappedf((Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) - vram_stage) / 1048576.0, 0.1),
		"spawn_ms": snappedf(spawn_ms, 0.1), "first_max_ms": snappedf(Array(first).max(), 0.1),
		"static_mib": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)}
	out["debug_build"] = OS.is_debug_build()
	out["gpu"] = RenderingServer.get_video_adapter_name()
	print("CROWD ", JSON.stringify(out))
	DirAccess.make_dir_recursive_absolute("user://bench")
	FileAccess.open("user://bench/crowd.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	FileAccess.open("user://bench/done", FileAccess.WRITE).store_string("1")
	quit()


func _tough(e: Enemy) -> void:
	if e == null:
		return
	e.health.max = 10000000
	e.health.current = 10000000


## 잡몹 3D 화면을 every 프레임에 한 번만 (프레임마다 다른 몫으로 나눠 고르게).
func _throttle(tick: int, every: int) -> void:
	var n := 0
	for c in spawner.get_children():
		if not (c is Enemy):
			continue
		var e := c as Enemy
		var rig := EnemySprite3D.rig_of(e)
		if rig == null or e.data.is_boss or e.data.is_elite or e.data.super_armor or e.data.boss_feel:
			continue
		var vp: SubViewport = rig.get("viewport")
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE if (tick + n) % every == 0 else SubViewport.UPDATE_DISABLED
		n += 1


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += 1.0 / 60.0
