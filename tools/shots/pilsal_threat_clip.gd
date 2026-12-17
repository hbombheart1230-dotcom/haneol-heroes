extends SceneTree
## 대장 필살 마지막 칼 실제 빠르기 클립 (12-17 밤 연구 '필살 위협'): 그 무대에 대장을 세우고 영웅(무적, 멈춤)을 앞에 둔 채
## 걸린 필살(BossPilsalClock.pending)을 게임 길 그대로 시작시켜, 마지막 칼 예고 시작 PRE초 전부터 친 뒤 POST초까지
## 매 STEP 프레임(60fps)마다 한 장. 그 구간 그리기 호출도 잰다. 보통(mode 0).
## godot --path . --resolution 540x1170 --fixed-fps 60 -s res://tools/shots/pilsal_threat_clip.gd -- <out> <무대 id> <대장 .tres> [old|new]
## 결과: <out>/f000.png …, 줄: THREAT <mode> windup <s> draws_avg <n> draws_max <n> shots <n>

const PRE := 0.4
const POST := 0.9
const STEP := 2
const SPOT := Vector2(0, 230)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var boss_path: String = a[2]
	var mode: String = a[3] if a.size() > 3 else "old"
	DirAccess.make_dir_recursive_absolute(out)
	SkillGrowthData.mode = 0
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	PilsalThreat.data().enabled = mode == "new"
	TelegraphStyleData.default().ring_brush = mode == "new"  # 예고 고리 붓결도 같이 (지금 = 20.10 매끈한 타원)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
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
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:  # 등장 깜박임이 끝난 뒤
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		player.global_position = at
		await process_frame
	var bb := BossBigBeat.of(e)
	if bb == null or bb.clock == null:
		print("THREAT %s 큰 박자 없음" % mode)
		quit()
		return
	bb.clock.pending = true
	bb.left = 0.0
	e.attack.hold_left = 0.0
	var ring: Array = []  # 마지막 칼 예고 시작 전 PRE초를 담아 두는 고리
	var keep := int(PRE * 60.0 / STEP)
	var n := 0
	var f := 0
	var started := -1
	var windup := 0.0
	var rows: Array = []
	while f < 60 * 14:
		player.global_position = at
		await RenderingServer.frame_post_draw
		var atk := e.attack
		if started < 0 and atk and atk.state == EnemyAttack.State.WINDUP and BossPilsalDodge.last(e, atk.data):
			started = f
			windup = atk._windup_total
			var sk := BossPilsalSky.of(e)
			print("SKY at last windup: %s a=%.2f max=%.2f" % [sk != null, sk.sky_a if sk else -1.0, sk.data.sky_max if sk else -1.0])
			for img: Image in ring:
				img.save_png("%s/f%03d.png" % [out, n])
				n += 1
		if f % STEP == 0:
			var img := root.get_texture().get_image()
			if started < 0:
				ring.append(img)
				if ring.size() > keep:
					ring.pop_front()
			else:
				img.save_png("%s/f%03d.png" % [out, n])
				n += 1
		if started >= 0 and f - started == 40 and OS.get_environment("HH_SKYTEST") != "":  # 하늘 있음·없음 같은 순간 두 장
			var sk2 := BossPilsalSky.of(e)
			if sk2:
				print("SKYTEST a=%.2f" % sk2.sky_a)
				sk2.visible = false
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("sky_off.png"))
				sk2.visible = true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("sky_on.png"))
		if started >= 0:
			rows.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			if f - started > int((windup + POST) * 60.0):
				break
		f += 1
	var s := 0.0
	var m := 0
	for r: int in rows:
		s += r
		m = maxi(m, r)
	print("THREAT %s windup %.2f draws_avg %.1f draws_max %d shots %d found %s" % [mode, windup, s / maxf(rows.size(), 1.0), m, n, started >= 0])
	quit()
