extends SceneTree
## 와키자카 지금 vs 결투꾼 gif (12-10): 한산 우두머리 앞에서 순신이 치고(0.26초마다) 2.5초마다 옆으로 내닫는다 (내닫기-치기 박자).
## 영웅은 무적 (우두머리 수를 끝까지 보여 주려고). 등장 카드는 건너뜀. 프레임 <출력>/f_000.png… + times.txt.
## godot --path . --resolution 330x587 -s res://tools/shots/duel_gif.gd -- <출력 폴더> [초] [countdown]
## countdown: 시작하자마자 우두머리 체력을 70% 줄 바로 아래로 — 필살 셈(무력화 체크·뒤로 내닫기·흰 받아치기 창)을 곧장 보여 준다.

const BOSS := "res://data/enemies/waegun_commander.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://duel_gif"
	var secs := float(a[1]) if a.size() > 1 else 22.0
	var countdown := a.size() > 2 and a[2] == "countdown"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(99999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load(BOSS) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for i in 240:  # 등장 카드가 지나가게
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
		await process_frame
	e.phase_invuln = 0.0
	if countdown:  # 70% 줄 바로 아래: 다음 틱에 필살 셈이 걸린다
		e.health.current = int(e.health.max * 0.69)
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var last_tap := -1000
	var last_dash := 0
	var side := 1.0
	var n := 0
	while true:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := Time.get_ticks_msec() - t0
		if now > secs * 1000.0 or not is_instance_valid(e) or e.health.is_dead():
			break
		player.grant_invulnerability(99999.0)
		var to_b := e.global_position - player.global_position
		if now - last_dash > 2500:
			last_dash = now
			side = -side
			player.request_dash(to_b.orthogonal().normalized() * side)
		elif to_b.length() > 140.0:
			player.set_move_input(to_b.normalized())
		else:
			player.set_move_input(Vector2.ZERO)
			if now - last_tap > 260:
				last_tap = now
				caster.combo_tap()
		FxLayer.numbers_hidden = false
		await RenderingServer.frame_post_draw
		if n % 4 == 0:
			shots.append(root.get_texture().get_image())
			lines.append(str(now))
		n += 1
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("DUELGIF frames %d boss_hp %.2f" % [shots.size(), float(e.health.current) / float(e.health.max) if is_instance_valid(e) else 0.0])
	quit()
