extends SceneTree
## 우두머리 레이드 장치 gif (12-08): 한산 우두머리 앞에서 — 금빛 카운터 신호 → 순신 반격이 창 안에 맞음('받아쳤다!', 무력화 게이지 크게)
## → 남은 게이지가 깎여 3초 무력화(쓰러짐, 게이지 '무력화'), 체력 줄 ×N. 프레임은 <출력>/f_000.png… + times.txt (frames_to_gif.py).
## godot --path . --resolution 720x1280 -s res://tools/shots/raid_gif.gd -- <출력 폴더>

const BOSS := "res://data/enemies/waegun_commander.tres"
const SECONDS := 6.5


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://raid_gif"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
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
		player.global_position = e.global_position + Vector2(0, 170)
		await process_frame
	e.phase_invuln = 0.0
	e.health.current = int(e.health.max * 0.8)  # 체력 줄이 몇 줄 깎인 모습 (피해 신호 없이: 단계·고르기가 안 열리게)
	BossBreak.chip(e, e.poise.gauge_max * 0.3)
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var cued := false
	var countered := false
	var broke := false
	var n := 0
	while true:
		if main.is_choosing():  # 레벨이 올라 고르기가 열렸으면 첫 카드 (찍지 않고 넘김)
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := Time.get_ticks_msec() - t0
		if now > SECONDS * 1000.0:
			break
		if not cued and now > 600:  # 금빛 카운터 신호
			cued = true
			for p: EnemyAttackData in e.attack.patterns:
				if p.counter_cue:
					AttackSwap.to(e.attack, p)
			e.attack.hold_left = 0.0
			e.attack.state = EnemyAttack.State.READY
			e.attack.begin_windup(e.global_position, player)
		if cued and not countered and now > 900:  # 창 안에 반격
			countered = true
			caster.cast(caster._instant_slot())  # 스킬 단추 누름과 같은 길 (창이 열려 있으면 반격)
		if countered and not broke and now > 2600:  # 남은 게이지가 깎여 무력화
			broke = true
			BossBreak.chip(e, e.poise.gauge_max)
		await RenderingServer.frame_post_draw
		if n % 2 == 0:
			var img := root.get_texture().get_image()
			img.resize(img.get_width() / 2, img.get_height() / 2)
			shots.append(img)
			lines.append(str(now))
		n += 1
		player.global_position = e.global_position + Vector2(0, 170)
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("RAIDGIF frames %d counters %d breaks %d" % [shots.size(), int(e.get_meta(BossCounter.HITS, 0)), int(e.get_meta(BossBreak.COUNT, 0))])
	quit()
