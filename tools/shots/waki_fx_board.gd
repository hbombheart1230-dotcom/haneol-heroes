extends SceneTree
## 와키자카 기술 효과 시간 흐름 판 + 그리기 비용 (사용자 12-15 "순신에 비해 와키 효과가 떨어지고 지속시간도 짧다"):
## 한산 무대에 와키자카를 세우고 영웅(무적, 멈춤)을 앞에 둔 채 기술 넷(3연 베기 · 갈고리 당기기 · 군기 꽂기 · 칼바람 쓸기)을
## 한 번씩 시켜, 친 순간부터 TIMES초마다 한 장씩 찍고 친 뒤 1.8초 동안 프레임마다 그리기 호출·도형 수를 잰다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/waki_fx_board.gd -- <out 폴더> [fx 경로]
## 결과: <out>/<기술>_<n>.png (n = TIMES 차례), 줄: WAKIFX <기술> draws_avg <n> draws_max <n> prims_avg <n> + WAKIFX idle ...
## fx 경로를 주면 그 벌(EnemyFxSet)을 와키자카에 걸어 찍는다 (전후 비교: 옛 벌을 임시 경로에 두고).

const BOSS := "res://data/enemies/waegun_commander.tres"
const TIMES := [0.05, 0.3, 0.6, 0.9, 1.2, 1.5]
const COST_FRAMES := 108
## 영웅 자리 (우두머리 기준): 3연 베기·군기 꽂기·갈고리가 모두 닿는 앞.
const SPOT := Vector2(0, 200)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://waki_board"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(BOSS) as EnemyData
	if a.size() > 1:
		d.attack_fx = load(a[1]) as EnemyFxSet
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false  # 부하 없이 (같은 장면 짝)
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	player.set_physics_process(false)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅 평타 그림이 섞이지 않게 (와키 그림만)
	var at: Vector2 = e.global_position + SPOT
	var idle: Array = []
	for i in 60:
		player.global_position = at
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	_print("idle", idle)
	var moves := [["combo", _find(e, "Duel_combo1", EnemyAttackData.Kind.CONE)], ["hook", _find(e, "Boss_hook", EnemyAttackData.Kind.PULL)],
		["flag", _find(e, "Boss_flag", EnemyAttackData.Kind.SLAM)],
		["beat", d.boss_feel.big_beat.attack if d.boss_feel and d.boss_feel.big_beat else null]]
	for m in moves:
		if m[1] == null:
			print("SKIP ", m[0])
			continue
		for i in 60:
			player.global_position = at
			await process_frame
		AttackSwap.to(e.attack, m[1])
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, player)
		EnemyActions.on_windup(e)
		var cap := int((m[1] as EnemyAttackData).windup * 60.0) + 240
		while e.attack.state == EnemyAttack.State.WINDUP and cap > 0:
			cap -= 1
			player.global_position = at
			await process_frame
		var rows: Array = []
		var shot := 0
		for f in COST_FRAMES:
			player.global_position = at
			await RenderingServer.frame_post_draw
			rows.append(_calls())
			if shot < TIMES.size() and f >= int(round(float(TIMES[shot]) * 60.0)):
				root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, m[0], shot])
				shot += 1
		_print(m[0], rows)
		e.attack.hold(9999.0)
		for i in 90:
			player.global_position = at
			await process_frame
		e.global_position = at - SPOT  # 갈고리·돌진으로 밀린 자리 되돌림
	quit()


func _find(e: Enemy, id: String, k: int) -> EnemyAttackData:
	for p: EnemyAttackData in e.attack.patterns:
		if p and p.resource_path.ends_with("::" + id):
			return p
	for p: EnemyAttackData in e.attack.patterns:
		if p and p.kind == k:
			return p
	return null


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _print(tag: String, rows: Array) -> void:
	var s := 0.0
	var m := 0.0
	var p := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
		p += r.y
	var n := maxf(rows.size(), 1.0)
	print("WAKIFX %s draws_avg %.1f draws_max %d prims_avg %.0f frames %d" % [tag, s / n, int(m), p / n, rows.size()])
