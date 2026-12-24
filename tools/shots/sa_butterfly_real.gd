extends SceneTree
## 사임당 큰 나비 실제 규칙으로 (28): 벌레 갈래를 잠근 판에서 풀벌레를 내어 센 적에 쌓고, 문턱을 넘으면 매화. 그림만 찍는 것은 sa_butterfly_clip: 대장급 적 하나에 벌레 자리 n곳 → 날아오름 → 꽂힘을 틀마다. 규칙 없이 그림 자리 함수만 부른다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/sa_butterfly_real.gd -- <출력> [무대] [갈래 id] [one|crowd|giant]  (crowd = 졸병 열넷이 둘러쌈, giant = 오이당)

const LEAD := SaButterflyFx.LEAD


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var way := StringName(a[2]) if a.size() > 2 else &"critter"
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	GameSettings.settings_path = OS.get_user_data_dir() + "/sa_bf_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[1]) if a.size() > 1 else &"chochungdo", &"shin_saimdang")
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
	var stage := StringName(a[1]) if a.size() > 1 else &"chochungdo"
	RushPath.grow(main.progress, main.build, BossRush.table().row(&"shin_saimdang", stage), way)
	print("[bf-real] rule=%s" % [CritterPile.rule() != null])
	var spot := ShotStage.brazier_spot(main) + Vector2(-70, 170)
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(999.0)
	player.facing = Vector2.RIGHT
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 99
	sp.waves.phase = WaveRunner.Phase.BOSS
	var foes: Array[Enemy] = []
	var mode := a[3] if a.size() > 3 else "one"
	var spots: Array[Vector2] = [Vector2(120, -30), Vector2(215, 60), Vector2(30, 130)]
	if mode == "crowd":
		for i in 14:
			spots.append(Vector2.from_angle(TAU * i / 14.0) * (95.0 + (i * 37) % 120))
	if mode == "giant":
		spots[0] = Vector2(130, -60)
	for at: Vector2 in spots:
		var first := "waegun_elite"
		if mode == "giant":
			first = OS.get_environment("HH_GIANT") if OS.has_environment("HH_GIANT") else "tsushima_pirate_chief"
		var d := load("res://data/enemies/%s.tres" % (first if foes.is_empty() else "waegun_soldier")).duplicate() as EnemyData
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
	var draws: Array[int] = []
	var shot := 0
	var fired := -1
	for f in 1500:  # 벌레가 쌓일 때까지 풀벌레를 되풀이, 문턱을 넘으면 0.5초 뒤 매화
		clock[0] += 1000.0 / 60.0
		var r := CritterPile.rule()
		var n := CritterPile.on_body(self, player, foes[0]).size() if r else 0
		if fired < 0 and f % 70 == 0:
			caster.cast(SkillCaster.Slot.TAP, 0.0, 1.0, 0.0)
		if fired < 0 and r and n >= r.pile_need:
			fired = f + 20
			print("[bf-real] pile=%d at frame %d" % [n, f])
		if fired >= 0 and f == fired:
			print("[bf-real] cast plum pile=%d" % n)
			caster.cast(SkillCaster.Slot.COUNTER, 0.0, 1.0, 0.0)
		await RenderingServer.frame_post_draw
		if fired >= 0 and f >= fired - 18:
			draws.append(_draws())
			root.get_texture().get_image().save_jpg("%s/j_%03d.jpg" % [out, shot], 0.9)
			shot += 1
			if shot > 130:
				break
	print("[bf-real] frames=%d" % shot)
	if draws.is_empty():
		draws.append(0)
	draws.sort()
	print("[bf-draws] base=%d med=%d max=%d" % [base, draws[draws.size() / 2], draws[-1]])
	GameTime.clock = Callable()
	await process_frame
	quit()


func _draws() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
