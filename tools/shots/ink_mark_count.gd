extends SceneTree
## 발묵 한 번에 적마다 붙는 검은 초승달(맞은 자국)을 센다 (32, 메인 12-26: 29와 견줌). 29의 판에서도 도는 것만 쓴다.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/ink_mark_count.gd -- <out 폴더> [졸병 수=14]
## 줄: [ink-mark] <base|full> 자국 a 때 [초:수 …]. 파일 <모드>_<ms>.jpg (자국이 새로 난 틀의 두 틀 뒤).


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var crowd := int(a[1]) if a.size() > 1 else 14
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/ink_mark_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	var main: Node = await ShotStage.open(self, &"chochungdo", &"shin_saimdang")
	for x in main.find_children("*", "Node", true, false):
		if x is StageHazards or x is AllyShow or x is BattleEvent:
			x.process_mode = Node.PROCESS_MODE_DISABLED
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	spawner.max_alive = 99
	spawner.waves.phase = WaveRunner.Phase.BOSS
	FxLayer.numbers_hidden = true
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	var b: RunBuild = main.build
	for mode: String in ["base", "full"]:
		if mode == "full":  # 넓게 · 많이(29는 깊은 먹) 셋씩, 그리고 먹 방울
			for id: StringName in [&"ink_dmg", &"ink_long"]:
				for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
					if u.id == id:
						for i in 3:
							b.apply(u)
			var ink := b.hero.kit.dash as InkBleedSkill
			if ink.splash_drops == 0:
				for u: UpgradeDef in b.hero.major_pool.upgrades:
					if u.id == &"ink_splash":
						b.apply(u)
			for i in 200:
				await process_frame
		for g in [Enemy.GROUP, CritterSkill.GROUP]:
			for n in get_nodes_in_group(g):
				n.queue_free()
		for i in 20:
			await process_frame
		var mid := spot + Vector2(0, -170)
		var foes: Array[Enemy] = [spawner.spawn_at(load("res://data/enemies/boss_general.tres"), mid)]
		for i in crowd:
			var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
			d.xp = 0
			foes.append(spawner.spawn_at(d, mid + Vector2.from_angle(TAU * i / float(crowd) + 0.3) * (175.0 + 85.0 * (i % 2))))
		for e in foes:
			e.speed_mult = 0.0
			e.attack = null
			e.set_physics_process(false)
			e.health.max = 9999999
			e.health.current = 9999999
		for i in 20:
			await process_frame
		player.facing = Vector2.UP
		VfxRng.seed_for_test(5)
		seed(5)
		caster.reset_cooldown(SkillCaster.Slot.DASH)
		player.set("_dash_start_pos", spot + Vector2(-170, -60))
		player.global_position = spot + Vector2(110, -60)
		caster.cast(SkillCaster.Slot.DASH, 0.0)
		var total := 0
		var beats := PackedStringArray()
		var snap := -1
		for f in 400:
			await RenderingServer.frame_post_draw
			var fresh := 0
			for m: Dictionary in Feedback.instance.decals.pieces._marks:
				if not m.has("counted"):
					m["counted"] = true
					fresh += 1
			if fresh > 0:
				total += fresh
				beats.append("%.2f:%d" % [f / 60.0, fresh])
				snap = f + 3
			if f == snap:
				var img := root.get_texture().get_image()
				var k := img.get_width() / root.get_visible_rect().size.x
				var at := root.get_canvas_transform() * mid * k
				var side := img.get_width()
				img.get_region(Rect2i(0, clampi(int(at.y) - side / 2, 0, img.get_height() - side), side, side)).save_jpg("%s/%s_%04d.jpg" % [out, mode, int(f * 1000.0 / 60.0)], 0.9)
		print("[ink-mark] %s 자국 %d 때 [%s]" % [mode, total, " ".join(beats)])
		ShotStage.move_hero(main, spot)
	quit()
