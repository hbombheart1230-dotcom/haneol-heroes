extends SceneTree
## 큰 박자 지금 vs 무력화 체크 C안 gif (12-09, 사용자 "필살이 어떤거야? 티도 안 나드라"): 한산 와키자카 앞에서 순신이 계속 치고,
## 0.8초에 큰 박자가 걸린다.  today = 지금 그대로 (외침 → 사슬)
##   c_ok = C안 (기 모으기 3초 체크 연출) → 2초에 게이지가 차 깨짐 (기세를 꺾었다)   c_fail = 체크를 못 깨 큰 박자가 그대로 (더 세게)
## godot --path . --resolution 330x587 -s res://tools/shots/beat_gif.gd -- <출력 폴더> <today|c_ok|c_fail>
## 프레임은 <출력>/f_000.png… + times.txt.

const BOSS := "res://data/enemies/waegun_commander.tres"
const SECONDS := 9.0
const BEAT_AT := 800
const OK_AFTER := 2000  # 체크가 걸린 뒤 이만큼에 깸


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://beat_gif"
	var mode: String = a[1] if a.size() > 1 else "today"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	if mode != "today":
		for kv in [["armor_mult", 0.75], ["check_armor", 0.4], ["check_time", 3.0], ["check_chip_k", 1.0], ["break_damage_mult", 1.6],
				["break_time", 3.5], ["break_hp_cap", 0.16], ["growth", 1.15], ["lock_after", 2.0]]:
			BossBreak.DATA.set(kv[0], kv[1])
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load(BOSS) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 120:
		player.global_position = e.global_position + Vector2(0, 130)
		await process_frame
	e.phase_invuln = 0.0
	e.attack.hold_left = 0.0
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var armed := false
	var forced := false
	var last_tap := -1000
	var arm_ms := -1
	var n := 0
	while true:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := Time.get_ticks_msec() - t0
		if now > SECONDS * 1000.0:
			break
		if now - last_tap > 260:
			last_tap = now
			caster.combo_tap()
		var bb := BossBigBeat.of(e)
		if not armed and now > BEAT_AT and bb and bb.state == BossBigBeat.State.WAIT:
			armed = true
			bb.left = 0.0
		if mode == "c_ok" and not forced and arm_ms >= 0 and now > arm_ms + OK_AFTER and BossBreakCheck.checking(e):
			forced = true
			BossBreak.chip(e, e.poise.gauge_max * 2.0)
		if arm_ms < 0 and int(e.get_meta(BossBigBeat.COUNT, 0)) > 0:
			arm_ms = now  # 큰 박자가 걸린 때 (gif 두 칸을 여기 맞춘다)
		FxLayer.numbers_hidden = false
		await RenderingServer.frame_post_draw
		if n % 2 == 0:
			shots.append(root.get_texture().get_image())
			lines.append(str(now))
		n += 1
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var g := FileAccess.open("%s/arm.txt" % out, FileAccess.WRITE)
	g.store_string(str(arm_ms))
	g.close()
	print("BEATGIF %s frames %d beats %d downs %d breaks %d" % [mode, shots.size(), int(e.get_meta(BossBigBeat.COUNT, 0)),
		int(e.get_meta(BossBigBeat.DOWNS, 0)), int(e.get_meta(BossBreak.COUNT, 0))])
	quit()
