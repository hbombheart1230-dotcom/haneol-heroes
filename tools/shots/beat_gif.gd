extends SceneTree
## 장면 끝 박자 gif (메인 12-08 "간격이 너무 짧아"): 실제 main에서
##   wave  = 보이는 적을 하나만 남기고 치운 뒤 마지막 적 처치 → 물결 끝 (슬로·먹 번짐·'N째 물결 끝' 글) → 강화 패가 뜨는 데까지
##   death = 영웅 쓰러짐 → 슬로·쓰러지는 자세·가장자리 먹 번짐 → 결과창까지
## 프레임 f_000.png… + times.txt (capture.yml gif_dir). 결과 줄에 패·결과창이 뜬 시각(ms)과 그리기 호출 평균·최대.
## godot --path . --resolution 720x1280 -s res://tools/shots/beat_gif.gd -- <out 폴더> <wave|death> [무대 id] [영웅 id]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode: String = a[1] if a.size() > 1 else "wave"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[2] if a.size() > 2 else "hansan_1592")
	GameSettings.hero_id = StringName(a[3] if a.size() > 3 else "yi_sun_sin")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	seed(5)
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	await _wait(5.0)  # 첫 물결 적이 나올 때까지
	var last: Enemy = null
	for c in sp.get_children():  # 영웅에게 가장 가까운 하나만 남긴다
		if c is Enemy and (last == null or c.global_position.distance_to(player.global_position) < last.global_position.distance_to(player.global_position)):
			last = c
	for c in sp.get_children():
		if c is Enemy and c != last:
			c.queue_free()
	sp.set_process(false)  # 이 장면 동안 새 적이 끼어들지 않게 (물결 끝은 아래에서 직접 알림)
	await process_frame
	main.major_pending = maxi(main.major_pending, 1)  # 물결 끝에 고를 패가 꼭 있게 (금빛 큰 변형 패)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var sum := 0.0
	var mx := 0
	var n := 0
	var shown_ms := -1
	var trigger_ms := 250
	var fired := false
	var hud: Hud = main.get(&"hud")
	while Time.get_ticks_msec() - t0 < (2600 if mode == "wave" else 3200):
		await RenderingServer.frame_post_draw
		var ms := Time.get_ticks_msec() - t0
		if not fired and ms >= trigger_ms:
			fired = true
			if mode == "death":
				player.health.current = 1
				player.health.kill()
			else:
				if is_instance_valid(last):
					last.health.kill()
				sp.breather.emit(true)  # 물결 끝 (SpawnWaves CLEARED와 같은 알림)
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum += dc
		mx = maxi(mx, dc)
		n += 1
		var up: bool = (main.is_choosing() and not main.offer_wait) if mode == "wave" else (hud != null and not hud.result_hold and not main.state.is_playing())
		if fired and shown_ms < 0 and up:
			shown_ms = ms - trigger_ms
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d 0" % ms)
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[beat-gif] %s %s frames %d shown_after_ms %d enabled %s draws_avg %d draws_max %d" % [mode, GameSettings.stage_id, shots.size(), shown_ms,
		str(SceneBeat.enabled), roundi(sum / maxi(n, 1)), mx])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
