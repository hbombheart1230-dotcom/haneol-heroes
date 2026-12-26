extends SceneTree
## 사임당 변형 견줌 (32): 완성 / 쓸어버리기 / 몰아치기를 같은 자리·같은 적으로 한 번씩. 720px 네모 jpg.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/form_si_clip.gd -- <out 폴더> <tap|dash|charge|counter> [무대=chochungdo] [졸병 수=14] [pair = 완성과 짝패 | fight = 대장이 실제로 공격한다 (예고가 보이나, 셋째 몰아치기만 길게)]
## 파일 <모드>_<쓴 뒤 ms>.jpg, times.txt ("<모드> <ms> draws N"). 변형은 패의 값을 넣어 게임과 같은 길로 나간다.

const MODES := ["full", "sweep", "focus"]
const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
const DASH := [Vector2(-170, -60), Vector2(110, -60)]  ## 내달린 길 (떼 앞을 가로질러)
const LEN := {&"tap": 130, &"dash": 170, &"charge": 170, &"counter": 170}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var slot := StringName(a[1])
	var stage := StringName(a[2]) if a.size() > 2 else &"chochungdo"
	var crowd := int(a[3]) if a.size() > 3 else 14
	var fight := a.size() > 4 and a[4] == "fight"
	var pair := a.size() > 4 and a[4] == "pair"  # 완성 / 완성 + 짝패 (화폭)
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
	for mode: String in (["focus"] if fight else ["full", "pair"] if pair else MODES + (["chase"] if slot in [&"charge", &"counter"] else [])):  # chase = 몰아치기를 진짜로 움직이는 대장에게
		for g in [Enemy.GROUP, CritterSkill.GROUP]:
			for n in get_nodes_in_group(g):
				n.queue_free()
		for n in main.find_children("*", "Node2D", true, false):
			if n is DamageZone:
				n.queue_free()
		for i in 20:
			await process_frame
		var mid := spot + (Vector2(130, -60) if mode == "chase" else Vector2(0, -170))  # 움직이는 대장은 영웅 옆에 (낱장 위로 잘리지 않게)
		var boss := spawner.spawn_at(load("res://data/enemies/boss_general.tres"), mid)
		var foes: Array[Enemy] = [boss]
		for i in crowd:
			var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
			d.xp = 0
			foes.append(spawner.spawn_at(d, mid + Vector2.from_angle(TAU * i / float(crowd) + 0.3) * (175.0 + 85.0 * (i % 2))))
		for e in foes:
			if not ((fight or mode == "chase") and e == boss):
				e.speed_mult = 0.0
				e.attack = null
				e.set_physics_process(slot in [&"charge", &"counter"] and e != boss)  # 화폭·매화는 졸병이 튕기는 것까지 본다. 제자리에 선 적 (셋을 같은 자리에서 견준다)
			e.health.max = 9999999
			e.health.current = 9999999
		for i in 20:
			await process_frame
		player.facing = Vector2.UP
		var def := caster.def_of(SLOTS[slot])
		for row: Array in [[&"flutter_ratio", &"critter_flutter", "sweep"], [&"prey_ratio", &"major_focus", "focus"], [&"spatter_ratio", &"ink_spatter", "sweep"], [&"burst_ratio", &"major_cloud", "focus"],
				[&"unroll_ratio", &"canvas_unroll", "sweep"], [&"clamp_ratio", &"canvas_clamp", "focus"], [&"branch_ratio", &"plum_branch", "sweep"], [&"rain_ratio", &"plum_rain", "focus"]]:
			if row[0] in def:  # 패의 값 그대로 (게임과 같은 길)
				def.set(row[0], _ratio(b, row[0], row[1]) if row[2] == ("focus" if mode == "chase" else mode) else 0.0)
		if &"one_target" in def:
			def.set(&"one_target", 1 if mode == "focus" else 0)
		if mode == "pair":
			b.apply(b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == (&"pair_ink" if slot == &"dash" else &"pair_bloom"))[0])
		if pair:  # 고른 알림 띠가 걷히고 나서, 대장은 휘청하지 않게
			for i in 150:
				await process_frame
			if boss.poise:
				boss.poise.immune_left = 999.0
		VfxRng.seed_for_test(5)
		seed(5)
		var clock := 0.0
		var late := pair and slot == &"dash"  # 먹이 걷힐 때(3초) 난다: 그 언저리만 찍는다
		for f in 270 if late else int(LEN[slot]) * (3 if fight else 1):
			if f == 0 if late else f % int(LEN[slot]) == 0:
				caster.reset_cooldown(SLOTS[slot])
				if slot == &"dash":
					player.set("_dash_start_pos", spot + DASH[0])
					player.global_position = spot + DASH[1]
				caster.cast(SLOTS[slot], 1.0 if slot == &"charge" else 0.0)
			await RenderingServer.frame_post_draw
			clock += main.get_process_delta_time()
			var ms := int(f * 1000.0 / 60.0)
			lines.append("%s %d draws %d" % [mode, ms, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			if f % (2 if pair else 5) == 0 and (not late or f >= 170):
				var img := root.get_texture().get_image()
				var k := img.get_width() / root.get_visible_rect().size.x
				var at := root.get_canvas_transform() * (mid.lerp(spot, 0.45 if pair else 0.6) + Vector2(0, -110.0 if slot == &"counter" and mode in ["focus", "chase"] else 0.0) if slot in [&"charge", &"counter"] else mid) * k
				var side := img.get_width()
				img.get_region(Rect2i(0, clampi(int(at.y) - side / 2, 0, img.get_height() - side), side, side)).save_jpg("%s/%s_%04d.jpg" % [out, mode, ms], 0.9)
		print("[박자] %s 틀 %d = %.2f초" % [mode, int(LEN[slot]), clock])
		ShotStage.move_hero(main, spot)
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()


## 변형 패가 올리는 값.
func _ratio(b: RunBuild, prop: StringName, id: StringName) -> float:
	for u in b.hero.major_pool.upgrades:
		if u.id == id:
			for m in u.mods:
				if m.property == prop:
					return m.value
	return 0.0
