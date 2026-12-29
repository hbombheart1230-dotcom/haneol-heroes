extends SceneTree
## 구루시마 31 클립 (12-25): 명량에 구루시마를 세우고 게임 길 그대로 — far = 영웅이 멀리 서 있기만 (바람 전/후, 바람 없는 가지에서도 돈다),
## aside = 바람 예고에 옆으로 비켜 섬, chain = 첫 필살 (사슬 끊기), tide = 둘째 필살 (물살 + 포격 + 지친 틈, 영웅은 살 곳으로 걷다 내닫음).
## 매 STEP 프레임(60fps)마다 한 장. 영웅 무적.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/kurushima_31_clip.gd -- <out> <far|aside|chain|tide|fail> <mode 0|1|2> [초]
## 줄: K31 t <초> dist <px> state <수 이름/상태> wind <0|1> draws <n> · K31_SUM shots draws_avg draws_max ok fail

const Clean := preload("res://tools/shots/promo_state.gd")  # 광고: HH_SHOT_CLEAN=1이면 글 없이 당겨, 모든 틀을 clip.mp4로

var STEP := 1 if Clean.clean_on() else 2


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var what: String = a[1] if a.size() > 1 else "far"
	var mode := int(a[2]) if a.size() > 2 else 0
	var pilsal := what in ["chain", "tide", "fail"]  # fail = 사슬을 못 끊고 마지막 타를 맞음 (광고)
	var secs := float(a[3]) if a.size() > 3 else (13.0 if pilsal else 9.0)
	DirAccess.make_dir_recursive_absolute(out)
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	if Clean.clean_on():
		(load("res://tools/shots/promo_clock.gd") as GDScript).call("apply")
		(load("res://tools/shots/store_look.gd") as GDScript).call("apply")
		physics_frame.connect(func() -> void: GameTime.film_ms += 1000 / 60 + (1 if Engine.get_physics_frames() % 3 else 0))
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	_clear(sp, null)
	sp.boss_data = load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.difficulty_mode = mode
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false
	_clear(sp, e)
	var aa := player.get_node_or_null("AutoAttack")
	if aa and what != "chain":
		aa.process_mode = Node.PROCESS_MODE_DISABLED
		for c in aa.get_children() + [aa]:  # 휘두르다 멈춘 칼 자국이 화면에 남지 않게
			if c is CanvasItem:
				(c as CanvasItem).hide()
	var at: Vector2 = e.global_position + (Vector2(0, 230) if pilsal else Vector2(60, 640))
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		player.global_position = at
		await process_frame
	var bb := BossBigBeat.of(e)
	if pilsal and bb and bb.clock:
		e.set_meta(BossBigBeat.COUNT, 1 if what == "tide" else 0)
		bb.clock.pending = true
		bb.left = 0.0
	player.global_position = at
	e.attack.hold_left = 0.0
	Clean.clean(main)
	var push := float(OS.get_environment("HH_SHOT_PUSH")) if Clean.clean_on() else 0.0
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	var zoom0 := Vector2.ONE
	for g in main.find_children("*", "GiantFrame", true, false):
		zoom0 = (g as GiantFrame)._rest
	var pushed := 0.0
	var n := 0
	var times := PackedStringArray()  # 인코딩 약속 (encode_frames.py): 장마다 지난 ms
	var s := 0.0
	var m := 0
	var dashed := false
	var begun := false
	for f in int(secs * 60.0):
		await RenderingServer.frame_post_draw
		player.move_input = Vector2.ZERO
		var wind := e.has_meta(&"far_wind_now")
		if pilsal and not begun:  # 필살이 열릴 때까지 자리를 지킨다 (조류에 밀려 화면 밖이 되면 안 걸린다)
			begun = BossBigBeat.active(e)
			player.global_position = at
		if what == "aside" and wind and absf(player.global_position.x - at.x) < 190.0:
			player.move_input = Vector2.RIGHT
		elif what in ["chain", "fail"] and e.has_meta(PilsalHookAnswer.AIM):  # fail: 팽팽한 사슬 한가운데에 갇혀 선다
			var spot := PilsalHookAnswer.strike_point(PilsalHookAnswer.mouth(e), e.get_meta(PilsalHookAnswer.AIM), 0.05 if what == "chain" else 0.3) + (Vector2(0, 70) if what == "fail" else Vector2.ZERO)
			if player.global_position.distance_to(spot) > 40.0:
				player.move_input = (spot - player.global_position).normalized()
		elif what == "tide":
			if PilsalRange.active(e) and PilsalRange.hits(e, player):
				var out_dir: Vector2 = e.get_meta(PilsalRange.DIR)
				player.move_input = out_dir
				if e.has_meta(PilsalRange.LOCKED) and not dashed:
					dashed = true
					player.request_dash(out_dir)
			elif BossBigBeat.of(e).state == BossBigBeat.State.DOWN:  # 지친 틈: 다가가 선다
				if player.global_position.distance_to(e.global_position) > 230.0:
					player.move_input = (e.global_position - player.global_position).normalized()
			else:  # 포격: 표시 밖으로 걷는다
				for c in sp.get_children():
					if c is BossMark and (c as BossMark).contains(player.global_position):
						var off := player.global_position - (c as BossMark).global_position
						player.move_input = off.normalized() if off.length() > 4.0 else Vector2.LEFT
						break
		if what == "chain" and e.has_meta(BossPilsalAnswer.OK):  # 끊자마자 거인에게 내닫고 다가가 벤다
			var to_giant := e.global_position - player.global_position
			if not dashed:
				dashed = true
				player.request_dash(to_giant.normalized())
			elif to_giant.length() > 170.0:
				player.move_input = to_giant.normalized()
		if what == "fail" and (f == 862 or f == 1128):  # 칼이 높이 섰을 때와 물벽이 올 때: 물러나 내닫는다
			player.request_dash((player.global_position - e.global_position).normalized())
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		s += draws
		m = maxi(m, draws)
		Clean.hush(main)
		if push > 0.0 and cam and PilsalHookAnswer.bitten(e):  # 광고: 사슬이 박히면 카메라가 영웅에게 다가간다
			pushed = minf(pushed + 1.0 / 60.0 / 1.4, 1.0)
			for g in main.find_children("*", "GiantFrame", true, false):  # 거인 판의 카메라는 이 노드가 매 틀 잡는다
				(g as GiantFrame)._rest = zoom0 * lerpf(1.0, push, ease(pushed, 0.3))
		if f % STEP == 0:
			if Clean.clean_on():
				root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, n], 0.95)
			else:
				root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, n])
			times.append("%d K31" % (n * STEP * 1000 / 60))
			n += 1
		if f % 10 == 0:
			print("K31 t %.2f dist %.0f state %s/%d wind %d draws %d" % [f / 60.0, player.global_position.distance_to(e.global_position), e.attack.data.resource_name, e.attack.state, int(wind), draws])
	print("K31_SUM shots %d draws_avg %.1f draws_max %d ok %d fail %d" % [n, s / maxf(secs * 60.0, 1.0), m, int(e.get_meta(BossPilsalAnswer.OK, 0)), int(e.get_meta(BossPilsalAnswer.FAIL, 0))])
	var tf := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	tf.store_string("\n".join(times) + "\n")
	tf.close()
	if Clean.clean_on():
		var rc := OS.execute("ffmpeg", ["-v", "error", "-y", "-framerate", "60", "-i", out + "/f_%04d.jpg", "-vf", "scale=out_range=tv,format=yuv420p", "-c:v", "libx264", "-crf", "16", out + "/clip.mp4"])
		for x in DirAccess.get_files_at(out):
			if rc == 0 and x.ends_with(".jpg"):
				DirAccess.remove_absolute(out + "/" + x)
	quit()


func _clear(sp: EnemySpawner, keep: Enemy) -> void:
	for c in sp.get_children():
		if c is Enemy and c != keep:
			c.free()
