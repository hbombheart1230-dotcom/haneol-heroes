extends SceneTree
## 광폭 전·후 빠르기 gif 낱장 (12-20 사용자 "광폭전 보통 광폭후 아주 빠르게", 광폭 50%까지 채움): 실제 전장·영웅(무적, 제자리)으로
## 우두머리를 세우고 (게임처럼 BossSpeed.apply — 광폭 전 단계), pre초 찍은 뒤 체력을 뽑은 문턱(line) 아래로 → 광폭 외침(무적·채우기)
## → 광폭 후 빠르기. 실제 시간 10장/초.
## godot --path . --resolution 720x1280 -s res://tools/shots/frenzy_speed_gif.gd -- <출력 폴더> [우두머리 id=yodong_murongxi] [전장=yodong_402] [영웅=gwanggaeto] [pre=4] [post=16] [line=0.3] [거리=260]
## 결과: f_000.png… (360x640) + times.txt ("ms 글자": P 광폭 전 시작, R 광폭 시작, F 외침 끝 — 광폭 후) + states.txt (이동 속도·체력 %·공격)

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var boss_id: String = a[1] if a.size() > 1 else "yodong_murongxi"
	var stage := StringName(a[2] if a.size() > 2 else "yodong_402")
	var hero := StringName(a[3] if a.size() > 3 else "gwanggaeto")
	var pre := float(a[4]) if a.size() > 4 else 4.0
	var post := float(a[5]) if a.size() > 5 else 16.0
	var line := float(a[6]) if a.size() > 6 else 0.3
	var gap := float(a[7]) if a.size() > 7 else 260.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/frenzy_gif_%d.cfg" % OS.get_process_id()
	seed(7)
	main = await ShotStage.open(self, stage, hero)
	await _wait(3.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = BossSpeed.apply(load("res://data/enemies/%s.tres" % boss_id) as EnemyData)  # 게임(StageApply)처럼 광폭 전 단계 + 광폭 후 표시
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():  # 강화 고르기 화면이 뜨지 않게 (찍기만)
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	var home := player.global_position + Vector2(0, -gap)
	e.global_position = home
	e.attack.hold(9999.0)
	for i in 30:
		ShotStage.move_hero(main, home + Vector2(0, gap))
		await process_frame
	await _wait(3.5)  # 이름 띠·등장 연출
	e.global_position = home
	var spot := home + Vector2(0, gap)
	ShotStage.move_hero(main, spot)
	e.set_meta(FrenzyRoll.LINE, line)  # 찍기: 문턱을 정해 둠 (게임은 싸움마다 10~50% 뽑기)
	e.health.current = int(e.health.max * (line + 0.04))
	e.attack.hold_left = 0.0
	var lines := PackedStringArray()
	var states := PackedStringArray()
	var n := int((pre + post) * 10.0)
	var t0 := Time.get_ticks_msec()
	var fired := false
	var back := false
	var speed0 := e.move_speed
	for i in n:
		while Time.get_ticks_msec() - t0 < i * 100:
			await process_frame
		var mark := "P" if i == 0 else ""
		if not fired and i >= int(pre * 10.0) and is_instance_valid(e):
			fired = true
			e.health.current = int(e.health.max * (line - 0.01))
			BossPhases.on_damaged(e)
			mark = "R"
		if fired and not back and is_instance_valid(e) and BossFrenzy.on(e) and not BossFrenzyRoar.roaring(e):
			back = true
			mark = "F"
		if is_instance_valid(player) and not player.is_dashing():
			player.velocity = Vector2.ZERO
			if player.global_position.distance_to(spot) > 60.0:
				ShotStage.move_hero(main, spot)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		img.save_png("%s/f_%03d.png" % [out, i])
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, mark])
		var st := ""
		if is_instance_valid(e):
			st = "move %.0f hp %.0f%% %s" % [e.move_speed, e.health.percent() * 100.0, String(e.attack.data.resource_name) if e.attack and e.attack.data else ""]
		states.append(st)
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	fl = FileAccess.open(out + "/states.txt", FileAccess.WRITE)
	fl.store_string("\n".join(states))
	fl.close()
	print("[frenzy-gif] %s frames %d move %.0f -> %.0f hp %.0f%%" % [boss_id, n, speed0, e.move_speed if is_instance_valid(e) else -1.0,
		e.health.percent() * 100.0 if is_instance_valid(e) else -1.0])
	quit()


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
