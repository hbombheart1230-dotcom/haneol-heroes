extends SceneTree
## 굳는 순간의 과녁 점 (LockCue, 12-25): 지옥에서 따라오던 공격이 굳기 전 · 굳는 순간 · 굳은 뒤.
## godot --path . --resolution 720x1280 -s res://tools/shots/lock_dot_board.gd -- <출력 폴더> <판 id> <적> [꼴 이름 THRUST·SLAM]
## 결과: <적>_<n>.png (n = 0 따라오는 중 · 1 굳은 지 0.06초 · 2 굳은 지 0.2초 · 3 치기 직전)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var main := await ShotStage.open(self, StringName(args[1]))
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(999.0)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(4.5)
	for c in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	sp.difficulty_mode = 2
	var data := BossLevels.apply(load("res://data/enemies/%s.tres" % args[2]) as EnemyData, 2)
	var e := sp.spawn_at(data, p.global_position + Vector2(0, -150))
	await _wait(1.2)
	e.set_physics_process(false)
	e.global_position = p.global_position + Vector2(0, -150)
	var d: EnemyAttackData = null
	for x: EnemyAttackData in _all(data):
		if d == null and LockCue.lock_of(x) > 0.0 and (args.size() < 4 or args[3] == EnemyAttackData.Kind.find_key(x.kind)):
			d = x
	if d == null:
		print("[lock-dot] 없음")
		quit(1)
		return
	var a := e.attack
	a.state = EnemyAttack.State.READY
	a.shot_gate = Callable()
	a.data = d
	print("[lock-dot] %s %s 굳음 %.2f 시작 %s" % [e.data.id, d.move_name, LockCue.lock_of(d), a.begin_windup(e.global_position, p)])
	a.late_hold = 0.0
	EnemyActions.on_windup(e)
	var lock := LockCue.lock_of(d)
	for i in 4:
		a._timer = [lock + 0.15, lock - 0.06, lock - 0.2, 0.03][i]
		a.age = 10.0 - a._timer
		if i == 1:
			e.set_meta(LockCue.META, [a.windup_serial, 10.0 - lock])
		a.target_point = p.global_position
		a.aim_dir = Vector2.DOWN
		EnemySprite.tick(e, true)
		EnemySprite.pose(e, 0.0)
		e.queue_redraw()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, args[2], i])
	quit()


func _all(e: EnemyData) -> Array:
	var out: Array = [e.attack] + e.patterns
	for ph in e.phases:
		if ph:
			out.append_array(ph.patterns)
	for x: EnemyAttackData in out.duplicate():
		var f := x.follow_up if x else null
		while f and not out.has(f):
			out.append(f)
			f = f.follow_up
	return out.filter(func(x: Variant) -> bool: return x != null)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
