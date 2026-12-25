extends SceneTree
## 우두머리 내려찍기 전·후 gif (사용자 시험판 12 "보스 무게추 좀 멋있게 바꿔 주고, 너무 짧게 팍 나와"): 실제 main에서 그 무대 우두머리에게
## 내려찍기 하나만 쥐여 주고 예고 시작부터 치고 난 뒤까지 프레임을 찍는다 (f_000.png… + times.txt, capture.yml gif_dir).
## 새 API를 쓰지 않아 고치기 전 가지에서도 같은 장면 (전·후 비교). 결과 줄에 프레임마다 그리기 호출 평균·최대.
## godot --path . --resolution 720x1280 -s res://tools/shots/slam_weight_gif.gd -- <out 폴더> [무대 id] [영웅 id] [공격 id] [거리 px] [난이도 0·1·2]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "gyeongbokgung_1433")
	var skill_id := String(a[3] if a.size() > 3 else "Ju_slam")
	var dist := float(a[4]) if a.size() > 4 else 260.0
	var mode := int(a[5]) if a.size() > 5 else 0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = StringName(a[2] if a.size() > 2 else "sejong")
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
	sp.difficulty_mode = mode
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.health.max = 99999
	player.health.current = 99999
	var boss := sp.spawn_boss()
	var atk: EnemyAttackData = null
	var lists: Array = [boss.data.patterns]
	for ph: BossPhaseData in boss.data.phases:
		lists.append(ph.patterns)
	for l: Array in lists:
		for p: EnemyAttackData in l:
			if p.resource_scene_unique_id == skill_id:
				atk = p
	if atk == null:
		print("[slam-gif] no attack ", skill_id)
		quit(1)
		return
	await _wait(4.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var single := atk.duplicate() as EnemyAttackData
	single.follow_up = null  # 하나만 (이어치기 없이)
	boss.attack.set_patterns([single])
	boss.attack.hold_left = 0.0
	var spot := player.global_position
	var hold := func() -> void:
		if is_instance_valid(boss):
			boss.global_position = spot + Vector2(0, -dist)
		player.global_position = spot
	var t := 0.0
	while t < 8.0 and not (boss.attack.state == EnemyAttack.State.WINDUP and boss.attack.data == single):
		hold.call()
		await process_frame
		t += 1.0 / 60.0
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var sum := 0.0
	var mx := 0
	var n := 0
	var struck_ms := -1
	while Time.get_ticks_msec() - t0 < 2600:
		await RenderingServer.frame_post_draw
		hold.call()
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum += dc
		mx = maxi(mx, dc)
		n += 1
		if struck_ms < 0 and boss.attack.state != EnemyAttack.State.WINDUP:
			struck_ms = Time.get_ticks_msec() - t0
			boss.attack.hold_left = 9.0  # 한 번만
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %d" % [Time.get_ticks_msec() - t0, boss.attack.state])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[slam-gif] %s %s mode %d frames %d struck_ms %d draws_avg %d draws_max %d" % [stage, skill_id, mode, shots.size(), struck_ms,
		roundi(sum / maxi(n, 1)), mx])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
