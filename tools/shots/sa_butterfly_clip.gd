extends SceneTree
## 사임당 큰 나비 그림만 (28): 대장급 적 하나에 벌레 자리 n곳 → 날아오름 → 꽂힘을 틀마다. 규칙 없이 그림 자리 함수만 부른다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/sa_butterfly_clip.gd -- <출력> <수 8~12> [무대]

const LEAD := SaButterflyFx.LEAD


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var n := int(a[1])
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	GameSettings.settings_path = OS.get_user_data_dir() + "/sa_bf_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[2]) if a.size() > 2 else &"chochungdo", &"shin_saimdang")
	for x in main.find_children("*", "Node", true, false):
		if x is StageHazards or x is AllyShow or x is BattleEvent:
			x.process_mode = Node.PROCESS_MODE_DISABLED
			if x is AllyShow:
				(x as CanvasItem).visible = false
	for i in 200:
		await process_frame
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var spot := ShotStage.brazier_spot(main) + Vector2(-70, 170)
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(999.0)
	player.facing = Vector2.RIGHT
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 99
	sp.waves.phase = WaveRunner.Phase.BOSS
	var foes: Array[Enemy] = []
	for at: Vector2 in [Vector2(120, -30), Vector2(215, 60), Vector2(30, 130)]:
		var d := load("res://data/enemies/%s.tres" % ("waegun_elite" if foes.is_empty() else "waegun_soldier")).duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, spot + at)
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
		foes.append(e)
	for i in 60:
		await process_frame
	var base := _draws()
	VfxRng.seed_for_test(5)
	seed(5)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	var ctx := caster.context()
	ctx.skill = caster.def_of(SkillCaster.Slot.COUNTER)
	var draws: Array[int] = []
	for f in 126:
		clock[0] += 1000.0 / 60.0
		if f == 6:
			var from: Array = []
			for i in n:
				from.append(foes[0].global_position + Vector2.from_angle(TAU * i / n) * Vector2(34, 26) + Vector2(0, -30))
			SaButterflyFx.launch(ctx, foes[0], n, from, LEAD)
			TickDelay.after(player, LEAD, func() -> void:
				SaButterflyFx.slam(ctx, foes[0], n, 900)
				ctx.hit(foes[0], 900))
		await RenderingServer.frame_post_draw
		draws.append(_draws())
		root.get_texture().get_image().save_jpg("%s/j_%03d.jpg" % [out, f], 0.9)
	draws.sort()
	print("[bf-draws] base=%d med=%d max=%d" % [base, draws[draws.size() / 2], draws[-1]])
	GameTime.clock = Callable()
	await process_frame
	quit()


func _draws() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
