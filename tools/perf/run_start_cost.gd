extends SceneTree
## 판 시작 예열 비용 (끊김 12-11): 실제 main 장면으로 고른 영웅·전장 판을 열고 처음 6초 동안
## 가장 긴 프레임, FxWarmup 시간, 잔상 동작 미리 읽기 시간, 6초 때 메모리(정적·텍스처)를 적는다. 싸우기 전후 비교용.
## godot --path . --resolution 720x1280 -s res://tools/perf/run_start_cost.gd -- <전장 id> <영웅 id>
## 결과 줄: RUNSTART <영웅> <전장> warm_ms <ms> ghost_ms <ms> ghost <동작,...> max_ms <ms> static_mb <MB> tex_mb <MB> vram_mb <MB>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "hansan_1592")
	var hero := StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	GameSettings.settings_path = OS.get_user_data_dir() + "/run_start_probe.cfg"
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(stage, hero)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var worst := 0.0
	var t_end := Time.get_ticks_msec() + 6000
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < t_end:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	var t0 := Time.get_ticks_usec()
	DashLookFx.warm(h)  # 이미 읽었으면 거의 0 (판 시작에서 했는지 보는 값은 ghost 목록)
	var ghost_ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("RUNSTART %s %s warm_ms %.1f ghost_ms %.2f ghost %s max_ms %.1f static_mb %.1f tex_mb %.1f vram_mb %.1f" % [hero, stage,
		FxWarmup.last_ms, ghost_ms, _ghost(h), worst,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	main.queue_free()
	await process_frame
	quit()


## 잔상 미리 읽기 목록 (예전 코드에는 없어 "-").
func _ghost(h: HeroData) -> String:
	var s: Script = DashLookFx
	for m in s.get_script_method_list():
		if m["name"] == "warm_anims":
			return ",".join(s.call("warm_anims", h))
	return "-"
