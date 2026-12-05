extends SceneTree
## 지옥 방향 틀기 (BossHell FEINT_TURN) 확인 그림: 우두머리 돌진 예고 중 영웅이 옆으로 비키면 예고가 반쯤 찼을 때 한 번 꺾이고,
## 꺾인 새 줄이 남은 예고 동안 보이는지. 프레임(f_000.png…) + times.txt → frames_to_gif.py.
## 화면은 우두머리와 영웅 사이에 고정, 시간은 SLOW배 느리게 (클라우드 렌더가 느려 꺾이는 순간을 여러 칸에 담으려고 — times.txt는 실제 시각이라 gif도 느리게 돈다).
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_turn_gif.gd -- <out 폴더> [무대 id] [영웅 id]

const SLOW := 4.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1]) if a.size() > 1 else &"hansan_1592"
	var hero_id := StringName(a[2]) if a.size() > 2 else &"yi_sun_sin"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, stage, hero_id)
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.difficulty_mode = 2  # 지옥 (방향 틀기는 min_mode 2)
	e.difficulty_level = 3
	var home := Vector2(-120, -300)
	var hero := Vector2(60, 160)
	for i in 220:
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = hero
	var turn: EnemyTraitData = null
	for t in e.data.traits:
		if t.kind == EnemyTraitData.Kind.FEINT_TURN:
			turn = t
	if OS.get_environment("HH_TURN_NOSTAMP") == "1":  # 그리기 비용 '전': 도장 없이
		turn.turn_stamp = 0.0
	if OS.get_environment("HH_TURN_STAMP_SCALE") != "":  # 확인용: 도장 크기 덮어쓰기
		turn.turn_stamp_scale = float(OS.get_environment("HH_TURN_STAMP_SCALE"))
	var pick: EnemyAttackData = null
	for p: EnemyAttackData in e.attack.patterns:  # 그 우두머리가 꺾는 꼴의 홑 공격 (이어치기 없는 것: 한산·경복궁 돌진, 초충도 혀)
		if turn.turn_kinds.has(int(p.kind)) and p.follow_up == null and p.windup >= turn.turn_min_total:
			pick = p
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.set_meta(&"hell_turn_n", 1)  # 다음 줄 공격이 둘째 → 이번 예고가 꺾을 차례 (게임에선 두 번에 한 번)
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)  # 게임처럼 예고 시작 처리 (지옥 늦춤·틀기 차례도 여기서)
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam:  # 화면 고정 (영웅을 따라가면 꺾임이 화면 흔들림에 묻힌다)
		cam.position_smoothing_enabled = false
		cam.top_level = true
		cam.global_position = (home + Vector2(300, 40)) * 0.5
		cam.zoom *= 0.8
	Engine.time_scale = 1.0 / SLOW
	var before := e.attack.aim_dir
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var stepped := false
	var turned_age := -1.0
	var draws: Array[int] = []
	while Time.get_ticks_msec() - t0 < 1500.0 * SLOW:
		await RenderingServer.frame_post_draw
		if not stepped and Time.get_ticks_msec() - t0 > 150.0 * SLOW:
			stepped = true
			hero = Vector2(300, 40)  # 예고 초반에 옆으로 비킴 → 반쯤에 꺾여 따라옴
		player.global_position = hero
		if is_instance_valid(e) and turned_age < 0.0 and absf(before.angle_to(e.attack.aim_dir)) > 0.01:
			turned_age = e.attack.age
			print("[turn-dbg] turned at age %.3f stamp_k %.2f ahead %.1f rim_node %s tell_level %d" % [turned_age, BossHell.turn_stamp_scale(e), BossHell.turn_stamp_ahead(e), e.has_node(^"TelegraphRim"), e.attack.tell_level])
		if is_instance_valid(e) and turned_age >= 0.0 and e.attack.age < turned_age + 0.25:  # 꺾인 뒤 도장 동안 그리기 호출
			draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if is_instance_valid(e) and e.attack.state == EnemyAttack.State.READY:
			e.attack.hold_left = 9.0  # 한 번만
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append(str(Time.get_ticks_msec() - t0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	var avg := 0.0
	for d in draws:
		avg += d
	print("[turn-cost] %s stamp %s frames %d draws_avg %.1f draws_max %d" % [stage, OS.get_environment("HH_TURN_NOSTAMP") != "1", draws.size(),
		avg / maxf(draws.size(), 1), draws.max() if not draws.is_empty() else 0])
	print("[turn-gif] %s turned %.1f deg frames %d" % [stage, rad_to_deg(before.angle_to(e.attack.aim_dir)) if is_instance_valid(e) else 0.0, shots.size()])
	quit()
