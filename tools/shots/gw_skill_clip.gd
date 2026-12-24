extends SceneTree
## 광개토 기술 한 번을 틀마다 (28, 낙뢰를 기준으로 나머지 기술 고치기). 같은 씨라 지금·새 그림을 나란히 놓을 수 있다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/gw_skill_clip.gd -- <출력 폴더> <dash|tap|counter> [start|s3|s4] [bolt]  (s3·s4 = 그 기술 패를 고른 3·4단계, bolt = 이어서 낙뢰)
## 줄: [gw-clip] slot stage / [gw-draws] base med max

const AFTER := 110
const SLOTS := {"dash": SkillCaster.Slot.DASH, "tap": SkillCaster.Slot.TAP, "counter": SkillCaster.Slot.COUNTER}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var kind := a[1]
	var grown := a.size() > 2 and a[2] != "start"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/gw_skill_clip_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	seed(4)
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	sp.waves.phase = WaveRunner.Phase.BOSS
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	var slot: SkillCaster.Slot = SLOTS[kind]
	if grown:
		_cards(main.get("build") as RunBuild, StringName(kind))
		SkillGrowthData.mode = -1  # 난이도·경지 상한 없이
		SkillGrowthData.top_open = true
		caster.def_of(slot).vfx_level = 9 if a[2] == "s4" else 6
	player.facing = Vector2.RIGHT
	for i in 9:
		var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		d.xp = 0
		var at := Vector2(-190.0 + 50.0 * i, (70.0 if i % 2 == 0 else -75.0) + (i * 31) % 40) if kind == "dash" else Vector2(60.0 + (i * 47) % 150, -130.0 + 32.0 * i)
		var e := sp.spawn_at(d, spot + at)
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 50:
		await process_frame
	var base := _draws()
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	var draws: Array[int] = []
	for f in AFTER + 6:
		clock[0] += 1000.0 / 60.0
		if f == 6:
			if kind == "dash":  # 왼쪽에서 달려온 셈
				player.set("_dash_start_pos", player.global_position + Vector2(-260, 60))
			caster.cast(slot, 0.0, 1.0, 0.0)
			print("[gw-clip] slot=%s drawn=%d" % [kind, SkillGrowthData.get_default().stage_of(caster.def_of(slot).vfx_level)])
		if f == 40 and a.size() > 3:
			caster.cast(SkillCaster.Slot.CHARGE, 1.0, 1.0, 0.0)
		await RenderingServer.frame_post_draw
		draws.append(_draws())
		root.get_texture().get_image().save_jpg("%s/j_%03d.jpg" % [out, f], 0.9)
	draws.sort()
	print("[gw-draws] base=%d med=%d max=%d" % [base, draws[draws.size() / 2], draws[-1]])
	GameTime.clock = Callable()
	await process_frame
	quit()


func _cards(b: RunBuild, target: StringName) -> void:
	var pool: Array = []
	pool.append_array(b.hero.upgrade_pool.upgrades)
	pool.append_array(b.hero.major_pool.upgrades)
	for u: UpgradeDef in pool:
		if u and u.mods.any(func(m: Resource) -> bool: return m.target == target):
			for i in maxi(u.max_stacks, 1):
				b.apply(u)
			print("[gw-clip] card ", u.id)


func _draws() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
