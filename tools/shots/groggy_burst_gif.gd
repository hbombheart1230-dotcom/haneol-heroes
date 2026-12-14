extends SceneTree
## 그로기 끝 밀쳐내기 gif (사용자 12-14): 실제 main에서 그 무대 우두머리를 그로기에 빠뜨리고 (기세를 꺾은 길, BossMomentum.GROGGY_NEXT)
## 그로기 끝을 hold초 뒤로 당긴 다음, 붙어 선 영웅이 터뜨림 예고 → 화면 끝까지 밀림 → 벽 튕김 → 휘청 → 다시 움직임까지 프레임을 찍는다
## (f_000.png… + times.txt, capture.yml gif_dir). 카메라는 게임 그대로. 결과 줄에 프레임마다 그리기 호출 평균·최대, 밀린 거리.
## HH_AP_GROGGY_BURST=0이면 밀쳐내기 끔 (전 그리기 수 비교용, 같은 장면).
## godot --path . --resolution 720x1280 -s res://tools/shots/groggy_burst_gif.gd -- <out 폴더> [무대 id] [영웅 id] [거리 px] [hold 초]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var dist := float(a[3]) if a.size() > 3 else 110.0
	var hold := float(a[4]) if a.size() > 4 else 0.5
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.health.max = 99999
	player.health.current = 99999
	var boss := sp.spawn_boss()
	await _wait(4.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var spot := player.global_position
	var place := func() -> void:
		if is_instance_valid(boss):
			boss.global_position = spot + Vector2(0, -dist)
		player.global_position = spot
	place.call()
	await process_frame
	boss.attack.cancel()  # 예고 중이면 무력화가 친 뒤로 밀리므로 (SwingThrough) 같은 프레임에 접고 바로 연다
	boss.attack.hold_left = 0.0
	boss.set_meta(BossMomentum.GROGGY_NEXT, true)  # 다음 무력화는 그로기
	BossBreak.open(boss)
	var groggy := boss.has_meta(BossFrame.GROGGY)
	boss.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + hold)
	boss._stun_left = minf(boss._stun_left, hold)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var sum := 0.0
	var mx := 0
	var n := 0
	var walls0 := player.knock.walls
	var far := 0.0
	var free_ms := -1
	var started := false
	while Time.get_ticks_msec() - t0 < 5000:
		await RenderingServer.frame_post_draw
		if not player.knock.active() and player.knock.starts == 0 and boss.attack.state != EnemyAttack.State.RECOVER:
			place.call()  # 맞기 전까지 그 자리
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum += dc
		mx = maxi(mx, dc)
		n += 1
		far = maxf(far, player.global_position.distance_to(spot))
		started = started or player.knock.active()
		if started and free_ms < 0 and not player.knock.active():
			free_ms = Time.get_ticks_msec() - t0
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %d" % [Time.get_ticks_msec() - t0, boss.attack.state])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[groggy-burst-gif] %s %s groggy %s bursts %d frames %d pushed_max %d walls %d free_ms %d draws_avg %d draws_max %d" % [stage,
		GameSettings.hero_id, groggy, int(boss.get_meta(BossGroggyBurst.COUNT, 0)), shots.size(), roundi(far),
		player.knock.walls - walls0, free_ms, roundi(sum / maxi(n, 1)), mx])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
