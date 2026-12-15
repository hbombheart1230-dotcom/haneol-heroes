extends SceneTree
## 대장 무력화 시간 흐름 판 (12-15 연구: 무력화가 잘 안 보임): 그 무대에 대장을 세우고 영웅(무적, 멈춤)을 앞에 둔 채
## 그로기(체크 안 깸과 같은 길)를 열어, 열기 전 한 장 + 연 뒤 TIMES초마다 한 장을 찍고, 열기 전·그로기 동안 그리기 호출을 잰다.
## 끝에 틀 밖 휘청(plain_break_time)도 한 번 열어 PLAIN초에 한 장.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_break_board.gd -- <out> <무대 id> <대장 .tres> [영웅 id] [strip|before] [strip 시각 쉼표]
## 결과: <out>/pre.png, g<n>.png (TIMES 차례), plain.png, 줄: BREAK <tag> draws_avg <n> draws_max <n> ...

const TIMES := [0.05, 0.3, 0.8, 1.6, 2.6, 3.5]
const PLAIN := 0.3
const PLAIN_2 := 0.7
const STRIP := [0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1, 2.4, 2.7, 3.0, 3.5, 4.0, 4.5]
const SPOT := Vector2(0, 200)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var boss_path: String = a[2]
	var hero := StringName(a[3]) if a.size() > 3 else &"yi_sun_sin"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load(boss_path) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	player.set_physics_process(false)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector2 = e.global_position + SPOT
	var idle: Array = []
	for i in 60:
		player.global_position = at
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	root.get_texture().get_image().save_png(out.path_join("pre.png"))
	if a.size() > 4 and a[4] == "strip":  # 쓰러짐 동작 시각 고르기: "groggy" 동작을 STRIP초마다 멈춰 찍는다
		var rig := EnemySprite3D.rig_of(e)
		e.set_physics_process(false)
		var ts: Array = Array(a[5].split(",")).map(func(x: String) -> float: return x.to_float()) if a.size() > 5 else STRIP
		for i in ts.size():
			rig.play_body(BreakSlump.KEY, false, float(ts[i]), 0.0)
			for k in 4:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/s%d.png" % [out, i])
		quit()
		return
	_print("idle", idle)
	if a.size() > 4 and a[4] == "before":  # 지금 모습 (무너짐 동작·휘청 글 끔): 같은 판에서 전후 비교
		var l: Live3DHeroData = EnemySprite3D.rig_of(e).data
		l.clips = l.clips.filter(func(c: Dictionary) -> bool: return String(c.get("key", "")) != BreakSlump.KEY)
		var sd: BreakSlumpData = BreakSlump.DATA
		sd.plain_word = ""
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:  # 등장 붉은 깜박임이 끝난 뒤에 연다 (12-16: 판의 0.05~0.3초 붉음은 이 깜박임이 겹친 것)
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		player.global_position = at
		await process_frame
	print("TINT pre %s" % _tint(main))
	e.set_meta(BossMomentum.GROGGY_NEXT, true)  # 그로기 길 (기세를 꺾음과 같은 열기)
	BossBreak.open(e)
	print("BREAK open broken=%s groggy=%s secs_left=%.2f" % [BossBreak.broken(e), e.has_meta(BossFrame.GROGGY), e._stun_left])
	var rows: Array = []
	var shot := 0
	var frames := int(round(float(TIMES[-1]) * 60.0)) + 2
	for f in frames:
		player.global_position = at
		e.global_position = at - SPOT
		await RenderingServer.frame_post_draw
		if BossBreak.broken(e):
			rows.append(_calls())
		if shot < TIMES.size() and f >= int(round(float(TIMES[shot]) * 60.0)):
			root.get_texture().get_image().save_png("%s/g%d.png" % [out, shot])
			print("TINT g%d %s" % [shot, _tint(main)])  # 붉은 물듦 출처 찾기 (12-16)
			shot += 1
	_print("groggy", rows)
	e.attack.hold(9999.0)
	for i in 120:
		player.global_position = at
		await process_frame
	e.remove_meta(BossFrame.REST)
	BossBreak.open(e)
	print("BREAK plain broken=%s groggy=%s" % [BossBreak.broken(e), e.has_meta(BossFrame.GROGGY)])
	for f in int(PLAIN_2 * 60.0) + 1:
		player.global_position = at
		e.global_position = at - SPOT
		await RenderingServer.frame_post_draw
		if f == int(PLAIN * 60.0):
			root.get_texture().get_image().save_png(out.path_join("plain.png"))
	root.get_texture().get_image().save_png(out.path_join("plain2.png"))
	quit()


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _print(tag: String, rows: Array) -> void:
	var s := 0.0
	var m := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
	print("BREAK %s draws_avg %.1f draws_max %d frames %d" % [tag, s / maxf(rows.size(), 1.0), int(m), rows.size()])


## 등장 붉은 분위기(BossBanner.mood)와 무대 CanvasModulate 색들.
func _tint(main: Node) -> String:
	var s := ""
	var b := main.get_node_or_null("HUD/BossBanner") as BossBanner
	if b:
		s += "banner_mood %.2f card %s " % [b.mood, b.card != null and b.card.showing()]
	for c in main.find_children("*", "CanvasModulate", true, false):
		s += "cm %s " % (c as CanvasModulate).color
	return s
