extends SceneTree
## 초충도 개구리 땅굴 솟기 캡처 (EnemyLeap): 우두머리에게 leap 공격을 시키고 영웅이 옆으로 비킬 때 그림자가 따라오는지 찍는다.
## 영웅은 무적. 프레임 f_000.png…와 times.txt (클라우드 capture.yml gif_dir).
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_leap_shot.gd -- <out 폴더> [무대 id] [영웅 id]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "chochungdo"), StringName(a[2] if a.size() > 2 else "shin_saimdang"))
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(-120, -300)
	var hero := Vector2(140, 200)
	for i in 220:
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = hero
	var pick: EnemyAttackData = null
	for p: EnemyAttackData in e.attack.patterns:  # 솟기·뛰기 공격
		if p.leap:
			pick = p
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)  # 게임처럼 예고 시작 처리 (솟기·뛰기 숨김, 함께 터질 표시)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var moved := false
	while Time.get_ticks_msec() - t0 < 3600:
		await RenderingServer.frame_post_draw
		if not moved and Time.get_ticks_msec() - t0 > 700:
			moved = true
			hero = Vector2(260, 60)  # 첫 돌진 뒤 영웅이 옆으로 비킴 → 이어 달림이 꺾는지
		player.global_position = hero
		if is_instance_valid(e) and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining():
			e.attack.hold_left = 9.0  # 한 번(이어치기 포함)만
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append(str(Time.get_ticks_msec() - t0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[leap-shot] %s %s frames %d" % [a[1], pick.resource_name if pick else "-", shots.size()])
	quit()
