extends SceneTree
## 휘청 (틀 밖 무력화) 실제 빠르기 클립 (12-16 연구: '휘청 안내가 너무 짧고 표시가 구림'): 그 무대에 대장을 세우고
## 영웅(무적, 멈춤)을 앞에 둔 채 등장 깜박임이 끝난 뒤 셈 밖 무력화를 열어, 연 순간 PRE초 전부터 휘청 끝 + POST초까지
## 매 STEP 프레임(60fps 기준)마다 한 장씩 찍는다. 휘청 동안 그리기 호출 평균도 잰다.
## godot --path . --resolution 540x1170 --fixed-fps 60 -s res://tools/shots/reel_clip.gd -- <out> <무대 id> <대장 .tres> [영웅 id] [old|new]
## old = 지금 모습 (ReelLook 끔), new = 새 모습 (ReelLook 켬). 결과: <out>/f000.png …, 줄: REEL <mode> secs <s> draws_avg <n> draws_max <n>

const PRE := 0.25
const POST := 0.5
const STEP := 2
const SPOT := Vector2(0, 200)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var boss_path: String = a[2]
	var hero := StringName(a[3]) if a.size() > 3 else &"yi_sun_sin"
	var mode: String = a[4] if a.size() > 4 else "old"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var look := load(ReelLook.PATH) as ReelLookData
	look.enabled = mode == "new"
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
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:  # 등장 붉은 깜박임이 끝난 뒤에 연다
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		player.global_position = at
		await process_frame
	var n := 0
	for f in int(PRE * 60.0):
		player.global_position = at
		e.global_position = at - SPOT
		await RenderingServer.frame_post_draw
		if f % STEP == 0:
			root.get_texture().get_image().save_png("%s/f%03d.png" % [out, n])
			n += 1
	e.remove_meta(BossMomentum.GROGGY_NEXT)
	BossBreak.open(e)  # 셈 밖 = 휘청
	var secs := e._stun_left
	var rows: Array = []
	for f in int((secs + POST) * 60.0):  # 대장은 놓아 둔다 (비틀 물러남이 보이게)
		player.global_position = at
		await RenderingServer.frame_post_draw
		if BossBreak.broken(e):
			rows.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if f % STEP == 0:
			root.get_texture().get_image().save_png("%s/f%03d.png" % [out, n])
			n += 1
	var s := 0.0
	var m := 0
	for r: int in rows:
		s += r
		m = maxi(m, r)
	print("REEL %s groggy=%s secs %.2f draws_avg %.1f draws_max %d frames %d shots %d" % [mode, e.has_meta(BossFrame.GROGGY), secs, s / maxf(rows.size(), 1.0), m, rows.size(), n])
	quit()
