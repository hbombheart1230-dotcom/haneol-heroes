extends SceneTree
## 첫 부르기 멈칫 재기 (같이 싸우는 영웅, 12-10): 실제 main 장면 원정 판에서 무대 띠가 지난 뒤 부르기를 누르고
## 그 뒤 FRAMES프레임의 최대 프레임(ms)·그리기 CPU(ms)를 적는다. skip=extra면 판 시작 예열에서 불려 올 영웅을 뺀다 (전).
## godot --path . --resolution 720x1280 -s res://tools/perf/summon_first_perf.gd -- <고른 영웅 id> <전장 id> [skip=extra] [nocutin] [twice]
## nocutin: 컷인 빼고 (원인 나누기), twice: 물러간 뒤 한 번 더 (첫 사용 비용인지 늘 드는 비용인지). SLOW 줄 = 33ms 넘는 프레임.
## 결과 줄: SUMMON<n> <고른 영웅> <주인 영웅> <warm|nowarm> ok <bool> call_ms <누른 틀 ms> max_ms <ms> render_ms <ms> frame <n> warmup_ms <ms>

const FRAMES := 60

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := StringName(args[0] if args.size() > 0 else "sejong")
	var stage := StringName(args[1] if args.size() > 1 else "hansan_1592")
	var nowarm := args.size() > 2 and args[2] == "skip=extra"
	if nowarm:
		FxWarmup.skip = PackedStringArray(["extra"])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = hero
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
	for i in 200:  # 무대 제목 띠
		await process_frame
	(main.get_node("EnemySpawner") as EnemySpawner).active = false
	(main.get_node("Player") as Player).grant_invulnerability(9999.0)
	var btn: HomeSummonButton = main.hud.summon_button if main.hud else null
	if btn == null:
		push_error("no summon button")
		quit(1)
		return
	if not btn._begun:
		btn.begin()
	btn.rules.charges = maxi(btn.rules.charges, 1)
	for i in 30:
		await process_frame
	await _measure(btn, args, hero, nowarm, 1)
	if "twice" in args:  # 둘째 부르기 (첫 사용 비용인지 늘 드는 비용인지)
		var until := Time.get_ticks_msec() + 14000  # 같이 싸우는 10초 + 물러감
		while Time.get_ticks_msec() < until or (btn.ally and is_instance_valid(btn.ally)):
			await process_frame
		btn.rules.charges = maxi(btn.rules.charges, 1)
		await _measure(btn, args, hero, nowarm, 2)
	quit()


## 한 번 누르고 FRAMES프레임 재기 (n = 몇 번째 부르기).
func _measure(btn: HomeSummonButton, args: PackedStringArray, hero: StringName, nowarm: bool, n: int) -> void:
	var worst := 0.0
	var proc := 0.0
	var at := 0
	if "nocutin" in args:  # 원인 나누기: 컷인 그림 빼고
		SkillCutin._last_ms = Time.get_ticks_msec()
	var b0 := Time.get_ticks_usec()
	var ok := btn.summon()
	var call_ms := (Time.get_ticks_usec() - b0) / 1000.0
	for i in FRAMES:
		var b := Time.get_ticks_usec()
		await process_frame
		var ms := (Time.get_ticks_usec() - b) / 1000.0
		if ms > 33.0:
			print("SLOW frame %d ms %.1f proc %.1f phys %.1f nodes %d tex_mem %.0f" % [i, ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
		if ms > worst:
			worst = ms
			at = i
			proc = RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
	print("SUMMON%d %s %s %s ok %s call_ms %.1f max_ms %.1f render_ms %.1f frame %d warmup_ms %.0f" % [n, hero,
		btn.rules.home.id if btn.rules.home else &"-", "nowarm" if nowarm else "warm", ok, call_ms, maxf(worst, call_ms), proc, at,
		FxWarmup.last_ms])

