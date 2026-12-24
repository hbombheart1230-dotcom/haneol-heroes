extends SceneTree
## 정음진 겹침 전후 (사용자 12-24): 0.7초마다 네 번 쓰고 0.5초마다 찍는다. single 끔 = 전, 켬 = 후.
## 판: boss = 대장 하나에 연달아 / pair = 가까운 적 둘(사이 90px)에 번갈아 / wide = 사이 170px, far = 사이 350px (고리 둘이 따로 서도 되는 거리).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/jeongeum_single_board.gd -- <out 폴더>
## <판>_<before|after>_<칸>.png, 줄: SJSINGLE <판> <전후> rings <최대> lost <피해>

const CASTS := [0, 42, 84, 126]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/sjsingle_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	for kind: String in ["boss", "pair", "wide", "far"]:
		for on: bool in [false, true]:
			ShotStage.move_hero(main, spot)
			var half: float = {"pair": 45.0, "far": 175.0}.get(kind, 85.0)
			var at: Array[Vector2] = []
			if kind == "boss":
				at.append(Vector2(0, -230))
			else:
				at.append_array([Vector2(-half, -230), Vector2(half, -230)])
			var foes: Array[Enemy] = []
			for q in at:
				var d := load("res://data/enemies/boss_general.tres" if kind == "boss" else "res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
				d.xp = 0
				var e := spawner.spawn_at(d, spot + q)
				e.health.max = 9999999
				e.health.current = 9999999
				e.process_mode = Node.PROCESS_MODE_DISABLED  # 서 있기만
				foes.append(e)
			for i in 40:
				await process_frame
			VfxRng.seed_for_test(9)
			var sk := caster.def_of(SkillCaster.Slot.TAP) as JeongeumSkill
			sk.single = on
			var most := 0
			for f in 240:
				if f in CASTS:
					if kind != "boss":  # 겨눌 적을 번갈아: 그쪽으로 한 걸음
						player.global_position = spot + Vector2(-half if CASTS.find(f) % 2 == 0 else half, 0)
					caster.reset_cooldown(SkillCaster.Slot.TAP)
					caster.cast(SkillCaster.Slot.TAP, 0.0)
				await RenderingServer.frame_post_draw
				var n := 0
				for o in get_nodes_in_group(OrbitGlyphs.GROUP):
					n += 0 if o.is_queued_for_deletion() or o.fading else 1
				most = maxi(most, n)
				if f % 30 == 15:
					root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, kind, "after" if on else "before", f / 30])
			var lost := 0
			for e in foes:
				lost += e.health.max - e.health.current
				e.queue_free()
			print("SJSINGLE %s %s rings %d lost %d" % [kind, "after" if on else "before", most, lost])
			for i in 180:
				await process_frame
	quit()
