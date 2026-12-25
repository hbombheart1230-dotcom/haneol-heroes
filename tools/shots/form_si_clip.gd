extends SceneTree
## 사임당 변형 견줌 (32): 완성 / 쓸어버리기 / 몰아치기를 같은 자리·같은 적으로 한 번씩. 720px 네모 jpg.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/form_si_clip.gd -- <out 폴더> <tap|dash> [무대=chochungdo] [졸병 수=14]
## 파일 <모드>_<쓴 뒤 ms>.jpg, times.txt ("<모드> <ms> draws N"). 모습만 보는 도구: 변형은 그림 함수를 바로 부른다.

const MODES := ["full", "sweep", "focus"]
const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH}
const DASH := [Vector2(-170, -60), Vector2(110, -60)]  ## 내달린 길 (떼 앞을 가로질러)
const LEN := {&"tap": 130, &"dash": 170}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var slot := StringName(a[1])
	var stage := StringName(a[2]) if a.size() > 2 else &"chochungdo"
	var crowd := int(a[3]) if a.size() > 3 else 14
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/form_si_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	var main: Node = await ShotStage.open(self, stage, &"shin_saimdang")
	for x in main.find_children("*", "Node", true, false):
		if x is StageHazards or x is AllyShow or x is BattleEvent:
			x.process_mode = Node.PROCESS_MODE_DISABLED
			if x is AllyShow:
				(x as CanvasItem).visible = false
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	spawner.max_alive = 99
	spawner.waves.phase = WaveRunner.Phase.BOSS
	var b: RunBuild = main.build
	for row in [&"wide", &"many"]:  # 두 줄 다 채움 (완성이 저절로 붙는다)
		var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
		for i in SkillRows.full():
			b.apply(c)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	var lines := PackedStringArray()
	FxLayer.numbers_hidden = true
	for mode: String in MODES:
		for g in [Enemy.GROUP, CritterSkill.GROUP]:
			for n in get_nodes_in_group(g):
				n.queue_free()
		for n in main.find_children("*", "Node2D", true, false):
			if n is DamageZone:
				n.queue_free()
		for i in 20:
			await process_frame
		var mid := spot + Vector2(0, -170)
		var boss := spawner.spawn_at(load("res://data/enemies/boss_general.tres"), mid)
		var foes: Array[Enemy] = [boss]
		for i in crowd:
			var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
			d.xp = 0
			foes.append(spawner.spawn_at(d, mid + Vector2.from_angle(TAU * i / float(crowd) + 0.3) * (175.0 + 85.0 * (i % 2))))
		for e in foes:
			e.speed_mult = 0.0
			e.attack = null
			e.set_physics_process(false)  # 제자리에 선 적 (셋을 같은 자리에서 견준다)
			e.health.max = 9999999
			e.health.current = 9999999
		for i in 20:
			await process_frame
		player.facing = Vector2.UP
		var def := caster.def_of(SLOTS[slot])
		if mode != "full":  # 완성의 번짐 대신 변형의 그림
			def.set(&"spill", 0)
			def.set(&"splash_drops", 0)
		if mode == "focus":
			def.set(&"long_cards", 0)  # 작은 나비 몫은 물결이 문다
		def.set(&"one_target", 1 if mode == "focus" else 0)
		VfxRng.seed_for_test(5)
		seed(5)
		var ctx := caster.context()
		var clock := 0.0
		for f in int(LEN[slot]):
			if f == 0:
				caster.reset_cooldown(SLOTS[slot])
				if slot == &"dash":
					player.set("_dash_start_pos", spot + DASH[0])
					player.global_position = spot + DASH[1]
				caster.cast(SLOTS[slot], 0.0)
			if slot == &"tap" and f == 30 and mode == "sweep":
				_spread(ctx, foes)
			if slot == &"tap" and f == 8 and mode == "focus":
				SaFlutterFx.prey(ctx, boss, boss.body_radius * boss.size_mult + 26.0, 9, 74.0)
			if slot == &"dash" and f == 12 and mode == "sweep":
				_spatter(ctx, player.global_position, foes)
			if slot == &"dash" and f == 45 and mode == "focus":
				var from := PackedVector2Array()
				for i in 7:
					from.append((spot + DASH[0]).lerp(spot + DASH[1], i / 6.0) + Vector2(0, 45.0 * (1 if i % 2 == 0 else -1)))
				SaInkThrowFx.burst(ctx, boss, from, boss.body_radius * boss.size_mult + 20.0, 250.0)
			await RenderingServer.frame_post_draw
			clock += main.get_process_delta_time()
			var ms := int(f * 1000.0 / 60.0)
			lines.append("%s %d draws %d" % [mode, ms, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			if f % 5 == 0:
				var img := root.get_texture().get_image()
				var k := img.get_width() / root.get_visible_rect().size.x
				var at := root.get_canvas_transform() * mid * k
				var side := img.get_width()
				img.get_region(Rect2i(0, clampi(int(at.y) - side / 2, 0, img.get_height() - side), side, side)).save_jpg("%s/%s_%04d.jpg" % [out, mode, ms], 0.9)
		print("[박자] %s 틀 %d = %.2f초" % [mode, int(LEN[slot]), clock])
		ShotStage.move_hero(main, spot)
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()


## 물린 적(앞줄 가운데) → 옆 다섯 → 그 옆 하나씩.
func _spread(ctx: SkillContext, foes: Array[Enemy]) -> void:
	var from := foes[4]
	var near := foes.filter(func(e: Enemy) -> bool: return e != from)
	near.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.global_position.distance_to(from.global_position) < y.global_position.distance_to(from.global_position))
	var hops: Array = []
	for i in 5:
		hops.append([from.global_position, near[i].global_position, 0.0])
	for i in 5:
		hops.append([near[i].global_position, near[5 + i].global_position, SaFlutterFx.FLY + 0.08 + 0.02 * i])
	SaFlutterFx.spread(ctx, from.global_position, hops, 70.0)


func _spatter(ctx: SkillContext, at: Vector2, foes: Array[Enemy]) -> void:
	var drops: Array = []
	for i in 6:
		drops.append([at, at + Vector2.from_angle(TAU * i / 6.0 + 0.4) * Vector2(1.0, 0.85) * (165.0 + 45.0 * (i % 2)), 0.02 * i, 74.0])
	for i in 6:
		var d: Array = drops[i]
		drops.append([d[1], (d[1] as Vector2) + Vector2.from_angle(TAU * i / 6.0 + (0.9 if i % 2 == 0 else -0.1)) * 135.0, SaInkThrowFx.FLY + 0.1 + 0.02 * i, 48.0])
	SaInkThrowFx.spatter(ctx, at, drops)
