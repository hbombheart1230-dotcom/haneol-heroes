extends SceneTree
## 빠질 길 막기 캡처 (BossFeelData.lane_flanks): 우두머리가 돌진만 하게 두고, 예고 끝 0.32초 전에 영웅이 내닫는다.
## side = 바로 옆으로 (띠에 맞음), clear = 줄·띠 모두 밖인 방향 (SimDodge.clear_dir, 배운 봇과 같음). off = 띠 끔 + 옆으로.
## godot --path . --resolution 720x1280 -s res://tools/shots/lane_flanks_gif.gd -- <out 폴더> [side|clear|off] [무대 id] [간격 px]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode: String = a[1] if a.size() > 1 else "side"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, StringName(a[2] if a.size() > 2 else "hansan_1592"), &"yi_sun_sin")
	var gap := float(a[3]) if a.size() > 3 else 250.0
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var atk := player.get_node_or_null("AutoAttack")
	if atk:
		atk.set_physics_process(false)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	if mode == "off":
		var d := sp.boss_data.duplicate() as EnemyData
		d.boss_feel = d.boss_feel.duplicate() as BossFeelData
		d.boss_feel.lane_flanks = null
		sp.boss_data = d
	var e := sp.spawn_boss()
	var home := Vector2(0, -gap * 0.5)
	var lane: EnemyAttackData = null
	for p in e.data.patterns:
		if (p as EnemyAttackData).kind == EnemyAttackData.Kind.CHARGE:
			lane = p
	for ph in e.data.phases:
		for p in ph.patterns:
			if lane == null and (p as EnemyAttackData).kind == EnemyAttackData.Kind.CHARGE:
				lane = p
	var only := lane.duplicate() as EnemyAttackData
	only.follow_up = null
	for i in 200:  # 이름 띠가 지나갈 때까지
		await process_frame
		e.attack.hold_left = 9.0
		e.global_position = home
		player.global_position = Vector2(0, gap * 0.5)
	e.attack.set_patterns([only])
	e.attack.hold_left = 0.0
	var dashed := false
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var hp0 := player.health.current
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2600:
		await RenderingServer.frame_post_draw
		if not dashed and e.attack.state == EnemyAttack.State.WINDUP and e.attack.windup_left() <= BossSim.REACT:
			dashed = true
			var p := player.global_position
			var first := SimDodge.side(e.attack.aim_dir, p - e.attack.aim_origin)
			var dir := first
			if mode == "clear":
				dir = SimDodge.clear_dir(e.attack, SimDodge._marks_of(null, e), p, first, player.dash_distance)
			player.request_dash(dir)
		elif e.attack.state == EnemyAttack.State.READY and dashed:
			e.attack.hold_left = 9.0  # 한 번만
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		var mk := 0
		for c in sp.get_children():
			if c is BossMark and not (c as BossMark).struck:
				mk += 1
		lines.append("%d %d st=%d p=(%d,%d) dash=%s inv=%s marks=%d" % [Time.get_ticks_msec() - t0, hp0 - player.health.current,
			e.attack.state, player.global_position.x, player.global_position.y, str(player.is_dashing()), str(player.is_invulnerable()), mk])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[flanks-gif] %s frames %d damage %d" % [mode, shots.size(), hp0 - player.health.current])
	quit()
