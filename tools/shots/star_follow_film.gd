extends SceneTree
## 합치지 말 것: 성좌진 완성, 38 (제자리에 다시 긋기)과 센 적을 따라 다시 긋기를 같은 씨앗·자리·적으로. 대장은 진짜로 움직인다. -- <출력>
const FRAMES := 372
var _clock: Array = [0.0]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/star_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	if OS.get_cmdline_user_args().size() > 1:
		await _film(out, OS.get_cmdline_user_args()[1] == "follow")
		quit()
		return
	for one in ["now", "follow"]:  # 판마다 새로 켠다: 다시 긋기 전까지 똑같은 싸움이게
		var said := []
		OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1680", "--fixed-fps", "60", "-s", "res://tools/shots/star_follow_film.gd", "--", out, one], said, true)
		for l in str(said[0]).split("\n"):
			if l.contains("[별]") or l.contains("SCRIPT ERROR"):
				print(l)
	_join(out)
	print("[별] 끝")
	quit()


func _film(out: String, follow: bool) -> void:
	seed(7)
	VfxRng.seed_for_test(7)
	FightRng.seed_run(7)
	var main: Node = await ShotStage.open(self, &"four_garrisons_1443", &"sejong", 7)
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.waves.phase = WaveRunner.Phase.BOSS
	var b := main.get("build") as RunBuild
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
		if u.row in [&"wide", &"many"] and u.weight > 0.0 and u.mods[0].target == &"charge":
			for i in SkillRows.full():
				b.apply(u)
	for u: UpgradeDef in b.hero.major_pool.upgrades:
		if u.id == &"star_redraw":
			b.apply(u)
	SynergyState.announce.clear()
	var sk := b.hero.kit.charge as ConstellationSkill
	sk.redraw_follow = follow
	print("[별] %s 별 %d 다시 %d" % [follow, sk.star_count(1.0), sk.redraws])
	for i in 200:
		await process_frame
	main.get_node("HUD").set("visible", false)
	var home := player.global_position
	seed(9)
	VfxRng.seed_for_test(9)
	FightRng.seed_run(9)
	_clock = [Time.get_ticks_msec() + 100.0]
	var c := _clock
	GameTime.clock = func() -> int: return int(c[0])
	var boss := _foe(sp, home + Vector2(0, -290), "four_garrisons_chief")
	for i in 5:
		_foe(sp, home + Vector2(0, -230) + Vector2.from_angle(TAU * i / 5.0 + 0.3) * (110.0 + 45.0 * (i % 2)), "fg_soldier")
	var top := CanvasLayer.new()
	top.layer = 100
	var word := Label.new()
	word.text = "따라가며 다시 긋기" if follow else "지금 (38)"
	word.add_theme_font_size_override("font_size", 64)
	word.add_theme_constant_override("outline_size", 12)
	word.add_theme_color_override("font_outline_color", Color(0.1, 0.09, 0.08))
	word.position = Vector2(28, 90)
	top.add_child(word)
	root.add_child(top)
	var dir := "%s/%s" % [out, "follow" if follow else "now"]
	DirAccess.make_dir_recursive_absolute(dir)
	var lines := PackedStringArray()
	var chain: Variant = null
	for f in FRAMES:
		_clock[0] += 1000.0 / 60.0
		if f == 24:
			player.facing = Vector2.UP
			var run: Variant = (player.get_node("SkillCaster") as SkillCaster).cast(SkillCaster.Slot.CHARGE, 1.0)
			print("[별] 별자리 ", run.pts if run else run)
			chain = run
		player.set_move_input(Vector2(-0.8, 0.45) if f > 70 and f < 140 else Vector2.ZERO)
		await RenderingServer.frame_post_draw
		if f % 30 == 0:
			print("[별] %d 대장 %s 영웅 %s 깎임 %d 별 %s" % [f, boss.global_position - home, player.global_position - home, boss.health.max - boss.health.current, [chain.next, chain.again, chain.cancelled, chain.finished] if chain else []])
		if f % 2 == 0:
			lines.append("%d %d" % [int(f * 1000.0 / 60.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			root.get_texture().get_image().save_png("%s/f_%03d.png" % [dir, f / 2])
	_save(dir, lines)
	GameTime.clock = Callable()
	SynergyState.reset()
	top.free()
	main.free()
	await process_frame


func _join(out: String) -> void:
	var dir := out + "/side"
	DirAccess.make_dir_recursive_absolute(dir)
	var lines := PackedStringArray()
	for i in FRAMES / 2:
		var a := Image.load_from_file("%s/now/f_%03d.png" % [out, i])
		var b := Image.load_from_file("%s/follow/f_%03d.png" % [out, i])
		var g := Image.create_empty(a.get_width() * 2 + 8, a.get_height(), false, a.get_format())
		g.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
		g.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 8, 0))
		g.save_png("%s/f_%03d.png" % [dir, i])
		lines.append("%d side" % int(i * 1000.0 / 30.0))
	_save(dir, lines)


func _save(dir: String, lines: PackedStringArray) -> void:
	var fl := FileAccess.open(dir + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()


func _foe(sp: EnemySpawner, at: Vector2, who: String) -> Enemy:
	var d := load("res://data/enemies/%s.tres" % who).duplicate() as EnemyData
	d.xp = 0
	var e := sp.spawn_at(d, at)
	e.health.max = 9999999
	e.health.current = 9999999
	return e
