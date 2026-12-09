extends SceneTree
## 우두머리 갑옷 전·후 gif (레이드 1안 시험 12-09): 한산 와키자카 앞에서 순신이 계속 친다 →
## 2.8초에 게이지를 채워 무력화 → 무력화 동안도 계속 친다. 체력 줄이 얼마나 빠지는지 비교.
##   before = 지금 규칙 (갑옷 없음, 무력화 3초 ×1.1)   after = 갑옷 ×armor, 무력화 time초 ×mult
## godot --path . --resolution 330x587 -s res://tools/shots/armor_gif.gd -- <출력 폴더> <before|after> [armor] [mult] [time]
## 프레임은 <출력>/f_000.png… + times.txt (frames_to_gif.py).

const BOSS := "res://data/enemies/waegun_commander.tres"
const SECONDS := 8.0
const BREAK_AT := 2800


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://armor_gif"
	var after := a.size() > 1 and a[1] == "after"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	if after:
		BossBreak.DATA.set("armor_mult", float(a[2]) if a.size() > 2 else 0.4)
		BossBreak.DATA.set("break_damage_mult", float(a[3]) if a.size() > 3 else 2.5)
		BossBreak.DATA.set("break_time", float(a[4]) if a.size() > 4 else 5.0)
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
		player.global_position = e.global_position + Vector2(0, 120)
		await process_frame
	e.phase_invuln = 0.0
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	var t0 := Time.get_ticks_msec()
	var hp0 := e.health.current
	var hp_at_break := -1
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var broke := false
	var last_tap := -1000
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
		if now - last_tap > 220:
			last_tap = now
			caster.combo_tap()
		if not broke and now > BREAK_AT:
			broke = true
			hp_at_break = e.health.current
			BossBreak.chip(e, e.poise.gauge_max * 2.0)
		e.attack.hold_left = 9999.0
		FxLayer.numbers_hidden = false  # 패 고르기를 건너뛰어도 숫자·글자가 숨은 채로 남지 않게 (gif 전용)
		await RenderingServer.frame_post_draw
		if n % 2 == 0:
			shots.append(root.get_texture().get_image())
			lines.append(str(now))
		n += 1
		player.global_position = e.global_position + Vector2(0, 120)
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("ARMORGIF %s frames %d hp lost before break %d, during+after %d, breaks %d" % ["after" if after else "before", shots.size(),
		hp0 - hp_at_break, hp_at_break - e.health.current, int(e.get_meta(BossBreak.COUNT, 0))])
	quit()
