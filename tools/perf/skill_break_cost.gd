extends SceneTree
## 기술 무력화 그림(BossSkillBreak 깎인 자리: 한지빛 획 + 먹 방울, 메인 12-13) 그리기 비용 (규칙 12-02: 켰을 때·껐을 때).
## 와키자카를 세워 두고 30프레임마다 같은 기술 맞음(피해 40, SKILL)을 넣으며 끔·켬 묶음을 번갈아 n묶음 프레임씩, 맞음 뒤 20프레임만 잰다.
## 끔 = 이 우두머리 사본에만 건 SkillBreakData 사본의 enabled 거짓 (공유 skill_break.tres는 안 건드림). 게이지는 깨지지 않게 크게 둔다.
## godot --path . --resolution 720x1280 -s res://tools/perf/skill_break_cost.gd -- [무대] [영웅] [frames] [out 폴더]
## 결과 줄: SKILLBREAKCOST off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>



func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "hansan_1592")
	var hero := StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	var n := int(a[2]) if a.size() > 2 else 240
	var out := a[3] if a.size() > 3 else ""  # 주면 켬 장면 한 장 (맞음 6프레임 뒤)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var sb := (load("res://data/combat/skill_break.tres") as SkillBreakData).duplicate() as SkillBreakData  # 이 도구만의 사본
	var d := e.data.duplicate() as EnemyData
	d.boss_feel = e.data.boss_feel.duplicate() as BossFeelData
	d.boss_feel.frame = e.data.boss_feel.frame.duplicate() as BossFrameData
	d.boss_feel.frame.skill_break = sb
	e.data = d
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = Vector2(0, -130)
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = Vector2(0, 130)
	for i in 150:
		await process_frame
		hold.call()
	var acc := {false: [0.0, 0.0, 0, 0, 0], true: [0.0, 0.0, 0, 0, 0]}  # 그리기 합, 도형 합, 수, 그리기 최대, 도형 최대
	for i in n * 2:  # 30프레임 묶음마다 끔·켬을 번갈아 (장면 흔들림이 한쪽에 몰리지 않게)
		var on := (i / 30) % 2 == 1
		if i % 30 == 0 and is_instance_valid(e):
			sb.enabled = on
			e.poise.gauge = 0.0
			e.poise.gauge_max = 400.0
			e.remove_meta(BossSkillBreak.CUT)
			BossSkillBreak.mark(e, BossSkillBreak.Kind.SKILL)
			BossBreak.on_damage(e, 40, true)
			BossSkillBreak.clear(e)
		await process_frame
		hold.call()
		if on and out != "" and i % 60 == 33:
			root.get_viewport().get_texture().get_image().save_png(out.path_join("skill_break_cut.png"))
		if i % 30 >= 20:
			continue  # 깎인 자리가 보이는 앞 20프레임만 (켬) / 같은 자리 (끔)
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		var a2: Array = acc[on]
		a2[0] += d
		a2[1] += p
		a2[2] += 1
		a2[3] = maxi(a2[3], d)
		a2[4] = maxi(a2[4], p)
	for on in [false, true]:
		var a3: Array = acc[on]
		print("SKILLBREAKCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %d prims_max %d" % ["on" if on else "off", a3[2],
			a3[0] / maxf(a3[2], 1.0), a3[3], roundi(a3[1] / maxf(a3[2], 1.0)), a3[4]])
	quit()
