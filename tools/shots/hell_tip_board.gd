extends SceneTree
## 지옥의 찌르기·돌진·부채 베기 (12-25 안): 바닥이 안 보이는 공격의 마지막 0.32초를 지금 / 붓빛 / 붓빛+호박빛 번쩍으로 찍고, 맞은 번쩍과 나란히.
## godot --path . --resolution 720x1280 -s res://tools/shots/hell_tip_board.gd -- <출력 폴더> [판 id]
## 결과: <이름>_<때>.png (이름 = now·tip·tint, 때 = 치기 0.45·0.24·0.06초 전), hit_<이름>.png = 왼쪽 적만 맞은 번쩍.

const FOES := ["waegun_soldier", "fg_soldier", "gu_yan_rider"]
const LOOKS := {"now": [false, Color.WHITE], "tip": [true, Color.WHITE], "tint": [true, Color(1.0, 0.68, 0.28)]}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var main := await ShotStage.open(self, StringName(args[1]) if args.size() > 1 else &"myeongnyang_1597")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(999.0)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(4.5)
	var ts := TellShowData.get_default()
	var foes: Array[Enemy] = []
	for i in FOES.size():
		var d := load("res://data/enemies/%s.tres" % FOES[i]) as EnemyData
		var kinds := [EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.CONE]
		sp.difficulty_mode = 2
		var e := sp.spawn_at(d, p.global_position + [Vector2(-190, -150), Vector2(200, -190), Vector2(20, 190)][i])
		foes.append(e)
		for a: EnemyAttackData in [d.attack] + d.patterns:
			if a and a.kind == kinds[i]:
				e.attack.data = a
				break
	await _wait(1.0)
	for e in foes:
		e.set_physics_process(false)
		e.attack.state = EnemyAttack.State.READY
		e.attack.shot_gate = Callable()
		print("[tip] %s %s start=%s" % [e.data.id, EnemyAttackData.Kind.find_key(e.attack.data.kind), e.attack.begin_windup(e.global_position, p)])
		e.attack.late_hold = 0.0
	for look: String in LOOKS:
		ts.tip_stroke = LOOKS[look][0]
		ts.strike_tint = LOOKS[look][1]
		for left: float in [0.45, 0.24, 0.06]:
			for e in foes:
				e.attack._timer = left
			await _shot(foes, "%s/%s_%02d.png" % [out, look, roundi(left * 100)])
		foes[0].reaction.on_hit(5, 40, Vector2.LEFT)
		foes[0].attack.state = EnemyAttack.State.READY
		await _shot(foes, "%s/hit_%s.png" % [out, look], true)
		foes[0].attack.state = EnemyAttack.State.WINDUP
	quit()


func _shot(foes: Array[Enemy], path: String, hit := false) -> void:
	for e in foes:
		if hit and e == foes[0]:
			e._flash = Feedback.feel_data().flash_time * 0.95
		EnemySprite.tick(e, true)
		EnemySprite.pose(e, 0.0)
		e.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	print("[tip] draws=%d %s" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), path.get_file()])
	root.get_texture().get_image().save_png(path)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
