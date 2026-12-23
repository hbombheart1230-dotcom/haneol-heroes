extends SceneTree
## 언 바닥(IceSheet)이 깔린 채 이만주의 필살 답(덫)이 시작되는 순간 (27, 메인 12-24): 얼음이 걷히는 0.35초 동안 덫과 겹쳐 보이나.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/ice_trap_shot.gd -- <out>   → t_00.png … (0.05초마다). 줄: ITRAP


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var main: Node = await ShotStage.open(self, &"four_garrisons_1443", &"sejong")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for i in 240:
		_keep(e, p)
		await process_frame
	e.attack.cancel()
	var a := BossFrenzySkill.built(e.data.boss_feel.frenzy_skill, e)
	e.attack.data = a
	e.attack.target_point = p.global_position
	BossDebuff.on_result(e, false)
	var f := BossDebuff.floor_of(e)
	f.left = 60.0
	for i in 72:
		_keep(e, p)
		await process_frame
	var bb := BossBigBeat.of(e)
	for i in 900:
		_keep(e, p)
		if PilsalTrapAnswer.of(e):
			break
		bb.clock.pending = true
		bb.clock.gap_left = 0.0
		bb.left = 0.0
		if i % 60 == 0:
			print("ITRAP 기다림 %d 상태 %d 남은 얼음 %.2f" % [i, bb.state, f.left if is_instance_valid(f) else -1.0])
		await process_frame
	print("ITRAP 덫 %s 얼음 %s" % [PilsalTrapAnswer.of(e) != null, "%.2f초" % f.left if is_instance_valid(f) else "없음"])
	for i in 30:
		_keep(e, p)
		await RenderingServer.frame_post_draw
		if i % 3 == 0:
			root.get_texture().get_image().save_png("%s/t_%02d.png" % [out, i])
			print("ITRAP 칸 %d 얼음 %s" % [i, "%.2f" % f.left if is_instance_valid(f) else "없음"])
	quit()


func _keep(e: Enemy, p: Player) -> void:
	p.health.current = p.health.max
	p.grant_invulnerability(0.05)
	e.health.current = e.health.max
