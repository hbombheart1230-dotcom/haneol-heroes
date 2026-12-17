extends SceneTree
## 필살 한 단계 위 전후 (12-16): 그 무대에 대장을 세우고 영웅(무적, 멈춤)을 앞에 둔 채 큰 박자 필살을 곧바로 시켜
## 예고 가운데(하늘) 한 장, 친 뒤 STRIKE_SHOTS초마다 한 장 찍고, 예고 시작부터 친 뒤 1.8초까지 그리기 호출·도형 수를 잰다.
## 전·후 가지에서 같은 도구로 (BossPilsalSky가 없는 가지는 하늘 없음). 보통(mode 0).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/pilsal_up_board.gd -- <out> <무대 id> <대장 .tres>
## 결과: <out>/w.png (예고 가운데), <out>/s<n>.png, 줄: PILSALUP <대장> beat <있음|없음> draws_avg <n> draws_max <n> prims_avg <n> frames <n>

const STRIKE_SHOTS := [0.15, 0.6]
const AFTER_FRAMES := 108
const SPOT := Vector2(0, 200)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var boss_path: String = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	SkillGrowthData.mode = 0
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(boss_path) as EnemyData
	sp.boss_data = d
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
	for i in 60:
		player.global_position = at
		await process_frame
	var beat: EnemyAttackData = d.boss_feel.big_beat.attack if d.boss_feel and d.boss_feel.big_beat else null
	if beat == null:
		print("PILSALUP %s beat 없음" % d.resource_path.get_file())
		quit()
		return
	AttackSwap.to(e.attack, beat)
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	BigBeatCueView.shout(e, d.boss_feel.big_beat.label)  # 외침 (게임의 _arm과 같은 소리·하늘)
	var rows: Array = []
	var mid := int(beat.windup * 60.0 * 0.6)
	var f := 0
	while e.attack.state == EnemyAttack.State.WINDUP and f < 600:
		player.global_position = at
		await RenderingServer.frame_post_draw
		rows.append(_calls())
		if f == mid:
			root.get_texture().get_image().save_png(out.path_join("w.png"))
		f += 1
	var shot := 0
	for i in AFTER_FRAMES:
		player.global_position = at
		await RenderingServer.frame_post_draw
		rows.append(_calls())
		if shot < STRIKE_SHOTS.size() and i >= int(round(float(STRIKE_SHOTS[shot]) * 60.0)):
			root.get_texture().get_image().save_png(out.path_join("s%d.png" % shot))
			shot += 1
	var s := 0.0
	var m := 0.0
	var p := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
		p += r.y
	var n := maxf(rows.size(), 1.0)
	print("PILSALUP %s beat %s draws_avg %.1f draws_max %d prims_avg %.0f frames %d" % [d.resource_path.get_file(), beat.move_name if beat.move_name != "" else String(beat.resource_name), s / n, int(m), p / n, rows.size()])
	quit()


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
