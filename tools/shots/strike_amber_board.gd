extends SceneTree
## 치기 직전 빛 전후 (12-25): 졸병 셋이 영웅을 치는 마지막 순간을 예전 흰빛 / 호박빛으로, 맞은 흰 번쩍과 나란히.
## godot --path . --resolution 720x1280 -s res://tools/shots/strike_amber_board.gd -- <출력 폴더> <판 id> <적+적+적> [더 큰 적]
## 결과: <now|amber>_<때>.png (때 = 치기 0.31·0.25·0.12·0.02초 전), hit.png = 가운데 적만 맞은 흰 번쩍.

const TIMES := [0.31, 0.25, 0.12, 0.02]
const AT := [Vector2(-170, -40), Vector2(-60, -140), Vector2(170, -60), Vector2(0, 190)]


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
	for c in main.get_children():  # 글 띠·단추는 가림
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var foes: Array[Enemy] = []
	sp.difficulty_mode = 2
	for id in Array(args[2].split("+")) + (Array(args[3].split("+")) if args.size() > 3 else []):
		foes.append(sp.spawn_at(load("res://data/enemies/%s.tres" % id), p.global_position + AT[foes.size()]))
	await _wait(1.0)
	for i in foes.size():
		var e := foes[i]
		e.set_physics_process(false)
		e.global_position = p.global_position + AT[i]
		e.attack.state = EnemyAttack.State.READY
		e.attack.shot_gate = Callable()
		print("[amber] %s start=%s" % [e.data.id, e.attack.begin_windup(e.global_position, p)])
		e.attack.late_hold = 0.0
	for look: String in ["now", "amber"]:
		for left: float in TIMES:
			for e in foes:
				e.attack._timer = left
			await _shot(foes, "%s/%s_%02d.png" % [out, look, roundi(left * 100)], look == "now")
	foes[1].attack.state = EnemyAttack.State.READY
	foes[1].reaction.on_hit(5, 40, Vector2.LEFT)
	foes[1]._flash = Feedback.feel_data().flash_time
	await _shot(foes, out + "/hit.png", false, true)
	quit()


func _shot(foes: Array[Enemy], path: String, old := false, hit := false) -> void:
	for e in foes:
		EnemySprite.tick(e, true)
		EnemySprite.pose(e, 0.0)
		if old:  # 예전 규칙: 몸 전체 1.6배 밝게
			e.sprite.modulate = Color(e.data.sprite_tint * Enemy.ai_data().strike_flash, 1.0)
		if hit and e == foes[1]:  # 맞은 흰 번쩍 (가장 셀 때)
			e.sprite.modulate = Color(1, 1, 1, EnemySprite.FLASH_BASE + 0.85)
		e.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	print("[amber] draws=%d %s mod %s" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), path.get_file(), foes[1].sprite.modulate])
	root.get_texture().get_image().save_png(path)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
