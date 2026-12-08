extends SceneTree
## 우두머리 등장 소개 카드 확인 gif (12-08 "적장·중간장 나올 때 원화 넣고 소개 대사"): 처음 보는 판으로 우두머리 하나(boss) 또는
## 중간 우두머리 셋(mids)을 내고 카드가 펼쳐지고 사라질 때까지 프레임(f_000.png…) + times.txt → frames_to_gif.py.
## HH_INTRO_OFF=1이면 소개 자료를 떼고 같은 장면 (그리기 호출 '전').
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_intro_gif.gd -- <out 폴더> <무대 id> <영웅 id> <boss|mids>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var hero_id := StringName(a[2])
	var mode: String = a[3] if a.size() > 3 else "boss"
	var off := OS.get_environment("HH_INTRO_OFF") == "1"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, stage, hero_id)
	GameSettings.tips_seen = PackedStringArray()  # 처음 보는 판
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.active = false
	var datas: Array[EnemyData] = []
	if mode == "mids":
		for w in (load("res://data/stages/%s.tres" % stage) as StageTheme).waves.waves:
			for g in (w as WaveData).elite_group:
				if g is EnemyData and (g as EnemyData).boss_feel and not datas.has(g):
					datas.append(g)
			if datas.size() >= 3:
				break
	else:
		datas.append(sp.boss_data)
	if off:
		for d in datas:
			d.intro = null
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var draws: Array[int] = []
	var t0 := Time.get_ticks_msec()
	var spawned := 0
	while Time.get_ticks_msec() - t0 < 4000.0:  # 카드 3.3초 + 여유
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_msec() - t0
		if spawned < datas.size() and t > 300 + spawned * 150:
			var at := player.global_position + Vector2(-220 + 220 * spawned, -330)
			if mode == "mids":
				sp.spawn_elite(at, datas[spawned])
			else:
				sp.boss_point = at
				sp.spawn_boss()
			spawned += 1
		draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append(str(t))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	var avg := 0.0
	for d in draws:
		avg += d
	print("[intro-cost] %s %s off=%s frames %d draws_avg %.1f draws_max %d" % [stage, mode, off, draws.size(), avg / maxf(draws.size(), 1),
		draws.max() if not draws.is_empty() else 0])
	quit()
