extends SceneTree
## 세종 짝패 '정오의 별' (32): 완성한 해시계 + 유성 1장. 짝 없음 / 짝 있음을 같은 자리·같은 적으로. 화면 너비 4:5 jpg.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/noon_star_clip.gd -- <out 폴더> [무대=manchuria_395] [졸병 수=14] [센 적=boss_general] [짝=noon|letters]
## 짝 letters = '별이 된 글자': 완성한 성좌진을 다 모아 놓음 (0 ms = 놓은 때). warn = 같은 것을 대장이 예고를 띄운 가운데.
## 파일 <off|on>_<해시계를 쓴 뒤 ms>.jpg, times.txt ("<모드> <ms> draws N"). 정오 = 450 ms, 닿음 = 810 ms.


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage: StringName = StringName(a[1]) if a.size() > 1 else &"manchuria_395"
	var crowd := int(a[2]) if a.size() > 2 else 14
	var letters := a.size() > 4 and a[4] == "letters"
	var caller: StringName = &"charge" if letters else &"counter"
	var called: StringName = &"tap" if letters else &"dash"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/noon_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, stage, &"sejong")
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var soldier: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var b: RunBuild = main.build
	for slot: StringName in [caller, called]:
		for row in [&"wide", &"many"]:
			var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
			for i in SkillRows.full() if slot == caller else (1 if row == &"wide" else 0):
				b.apply(c)
	var major := b.hero.major_pool.upgrades
	b.apply(major.filter(func(u: UpgradeDef) -> bool: return u.id == (&"star_redraw" if letters else &"sundial_shade"))[0])
	for i in 240:
		await process_frame
	var lines := PackedStringArray()
	for mode: String in (["off", "on", "warn"] if letters else ["off", "on"]):
		if mode == "on":
			b.apply(major.filter(func(u: UpgradeDef) -> bool: return u.id == (&"pair_letters" if letters else &"pair_noon"))[0])
			for i in 200:  # 짝 알림 글이 걷힐 때까지
				await process_frame
		var mid := player.global_position + Vector2(0, -230)
		var foes: Array[Enemy] = [spawner.spawn_at(load("res://data/enemies/%s.tres" % (a[3] if a.size() > 3 else "boss_general")), mid + Vector2(-70, -40))]
		for i in crowd:
			foes.append(spawner.spawn_at(soldier, mid + Vector2.from_angle(TAU * i / float(crowd) + 0.3) * (130.0 + 75.0 * (i % 2))))
		for e in foes:
			e.speed_mult = 0.0
			e.health.max = 9999999
			e.health.current = 9999999
			e.attack.hold(99.0)
		player.facing = Vector2.UP
		for f in 20:
			await process_frame
		caster.aim.active = letters
		caster.aim.dir = Vector2.UP
		var told := false
		for f in 420 if letters else 150:
			if mode == "warn" and f >= 188 and not told:  # ㄹ이 찍힐 때 예고가 떠 있게
				var hit := foes[0].attack
				hit.hold_left = 0.0
				hit.state = EnemyAttack.State.READY
				told = hit.begin_windup(foes[0].global_position, player)
				if told:
					EnemyActions.on_windup(foes[0])
					print("[별] 예고 %d ms %.2f초" % [int(f * 1000.0 / 60.0), hit.windup_left()])
			if f == 0:
				caster.cast(SkillCaster.Slot.CHARGE if letters else SkillCaster.Slot.COUNTER, 1.0 if letters else 0.0)
			await RenderingServer.frame_post_draw
			var ms := int((f + 1) * 1000.0 / 60.0)
			lines.append("%s %d draws %d" % [mode, ms, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			if f >= 18 and f < 66 and f % 3 == 0 or f % 15 == 0 or letters and f >= 150 and f < 320 and f % 3 == 0:
				var img := root.get_texture().get_image()
				var k := img.get_width() / root.get_visible_rect().size.x
				var at := root.get_canvas_transform() * (player.global_position + Vector2(0, -130)) * k
				var side := img.get_width()
				var tall := side * 5 / 4
				img.get_region(Rect2i(0, clampi(int(at.y) - tall / 2, 0, img.get_height() - tall), side, tall)).save_jpg("%s/%s_%04d.jpg" % [out, mode, ms], 0.9)
		print("[별] %s 대장 -%d 졸병 합 -%d" % [mode, foes[0].health.max - foes[0].health.current, foes.slice(1).reduce(func(n: int, e: Enemy) -> int: return n + e.health.max - e.health.current, 0)])
		for e in foes:
			e.queue_free()
		for i in 60:
			await process_frame
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
