extends SceneTree
## 거인 셋 전후 gif 낱장 (12-16 '초대형' — 소다·모용희·오이당): 실제 전장·영웅으로 우두머리를 세우고, 영웅(무적)을 정한 자리에 둔 채
## 실제 시간 10장/초로 찍는다. 같은 도구를 전(test/20.10 + 이 도구) · 후 가지에서 돌려 나란히 본다.
## godot --path . --resolution 720x1280 -s res://tools/shots/giant_gif.gd -- <출력 폴더> <우두머리 id> <전장> <영웅> [초=9] [거리=230] [frenzy|-] [카메라 더 올림=60]
## frenzy: 찍기 시작 때 체력을 광폭 문턱(보스 틀 frenzy_at) 바로 아래로 (모용희 변신). 영웅은 우두머리 아래 거리 px에 붙여 둔다
##   (가까우면 발 구르기·쓸기, 오이당은 거리를 두면 깡충 다가오며 물웅덩이).
## 결과: f_000.png… (360x640) + times.txt (ms) + states.txt (우두머리 공격 상태·이름) — frames_to_gif.py / capture.yml gif_dir.

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var boss_id: String = a[1]
	var stage := StringName(a[2])
	var hero := StringName(a[3])
	var secs := float(a[4]) if a.size() > 4 else 9.0
	var gap := float(a[5]) if a.size() > 5 else 230.0
	var frenzy := a.size() > 6 and a[6] == "frenzy"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/giant_gif_%d.cfg" % OS.get_process_id()
	seed(7)
	main = await ShotStage.open(self, stage, hero)
	await _wait(3.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load("res://data/enemies/%s.tres" % boss_id) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():  # 단계 문턱을 넘을 때 강화 고르기 화면이 뜨지 않게 (찍기만)
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	var home := player.global_position + Vector2(0, -gap)
	e.global_position = home
	e.attack.hold(9999.0)
	for i in 30:
		ShotStage.move_hero(main, home + Vector2(0, gap))
		await process_frame
	await _wait(3.5)  # 이름 띠·등장 연출이 지나갈 때까지
	e.global_position = home
	ShotStage.move_hero(main, home + Vector2(0, gap))
	var spot := home + Vector2(0, gap)
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam:  # 영웅과 거인 사이를 화면 가운데로 (영웅을 따라가면 거인 머리가 위 체력띠 밑으로 잘림 — 찍기만)
		cam.offset = Vector2(0, -gap * 0.5 - (float(a[7]) if a.size() > 7 else 60.0))  # 8번째 인자 = 더 올림 px (변신해 커지는 거인)
	if frenzy:
		var f := BossFrame.of(e)
		var at := f.frenzy_at if f else 0.5
		e.health.current = int(e.health.max * (at - 0.02))  # 방패벽 등이 맞기를 먹어 문턱을 늦게 넘던 일 (12초에야 변신) — 바로 넘김
		BossPhases.on_damaged(e)
	e.attack.hold_left = 0.0
	var lines := PackedStringArray()
	var states := PackedStringArray()
	var n := int(secs * 10.0)
	var t0 := Time.get_ticks_msec()
	for i in n:
		while Time.get_ticks_msec() - t0 < i * 100:
			await process_frame
		if is_instance_valid(player) and not player.is_dashing():
			player.velocity = Vector2.ZERO
			if player.global_position.distance_to(spot) > 60.0:  # 밀려나도 제자리로 (영웅은 무적 과녁)
				ShotStage.move_hero(main, spot)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		img.save_png("%s/f_%03d.png" % [out, i])
		var st := ""
		if is_instance_valid(e) and e.attack and e.attack.data:
			st = "%d %s" % [e.attack.state, String(e.attack.data.resource_name if e.attack.data.resource_name != "" else e.attack.data.move_name)]
		lines.append("%d" % (Time.get_ticks_msec() - t0))  # frames_to_gif 표시 글자(f·h·s)와 섞이지 않게 상태는 states.txt
		states.append(st)
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	fl = FileAccess.open(out + "/states.txt", FileAccess.WRITE)
	fl.store_string("\n".join(states))
	fl.close()
	print("[giant-gif] %s frames %d look %.2f" % [boss_id, n, EnemySprite.look(e) if is_instance_valid(e) else 0.0])
	quit()


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
