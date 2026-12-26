extends SceneTree
## 순신 기술 한 번 견줌 틀 (32, 29|31|32 낱장용): 무대·칸·넓게·많이 장 수를 정해 졸병 열둘 앞에서 한 번 쓰고 프레임을 저장한다.
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/yi_skill_sheet.gd -- <출력 폴더> <무대:칸:넓게:많이> … (예 noryang_1598:charge:4:4)
## 칸: tap = 해룡참, dash = 파도격, counter = 울돌목, charge = 칼바람. 프레임 f_NNN.jpg.

const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const SECS := 1.5


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/yi_sheet_%d.cfg" % OS.get_process_id()
	for i in range(1, args.size()):
		await _one(args[0], args[i])
	quit()


func _one(base: String, spec: String) -> void:
	var a: Array = [base] + Array(spec.split(":"))
	var out: String = a[0] + "/" + spec.replace(":", "_")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.hero_stages = {}
	seed(4)
	var main: Node = await ShotStage.open(self, StringName(a[1]))
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	FxLayer.numbers_hidden = true
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	sp.waves.phase = WaveRunner.Phase.BOSS
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	var build := main.get("build") as RunBuild
	for pair: Array in [["wide", int(a[3])], ["many", int(a[4])]]:
		for u: UpgradeDef in build.hero.upgrade_pool.upgrades:
			var hit: bool = (u.get("row") == StringName(pair[0])) if "row" in u else String(u.id).ends_with("_big" if pair[0] == "wide" else "_more")  # 29에는 줄이 없다: 넓게 = *_big, 많이 = *_more
			if hit and u.weight > 0.0 and String(u.mods[0].target) == a[2]:
				for i in (int(pair[1]) if "row" in u else mini(int(pair[1]), 3)):
					build.apply(u)
				break
	if a.size() > 5:  # 여섯째 칸 = 변형 카드 id (큰 변형 더미): 완성 뒤 그 변형을 고른다
		for u: UpgradeDef in build.hero.major_pool.upgrades:
			if String(u.id) == a[5]:
				build.apply(u)
	var ang := deg_to_rad(-90.0)
	player.facing = Vector2.from_angle(ang)
	for i in 12:
		var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, spot + Vector2.from_angle(TAU * i / 12.0 + 0.3) * (95.0 + 32.0 * (i % 5)))
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 40:
		await process_frame
	player.facing = Vector2.from_angle(ang)
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	var slot: int = SLOTS[a[2]]
	var sk := caster.def_of(slot)
	print("[sheet] %s %s radius=%s cone=%s" % [a[1], a[2], sk.get("radius"), sk.get("cone_deg")])
	for f in ceili(SECS * 60.0):
		clock[0] += 1000.0 / 60.0
		if f == 4:
			caster.cast(slot, 1.0 if a[2] == "charge" else 0.0, 1.0, 0.0)
		await RenderingServer.frame_post_draw
		if f % 2 == 0:
			var img := root.get_texture().get_image()
			img.save_jpg("%s/f_%03d.jpg" % [out, f], 0.85)
			var hp := player.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)  # 순신이 가운데 오는 정사각 자름 (가장자리는 검게)
			if f == 4:
				print("[sheet] hero px %s image %s view %s" % [hp, img.get_size(), root.get_visible_rect().size])
			var crop := Image.create(440, 440, false, img.get_format())
			crop.blit_rect(img, Rect2i(int(hp.x) - 220, int(hp.y) - 220, 440, 440), Vector2i.ZERO)
			crop.save_jpg("%s/c_%03d.jpg" % [out, f], 0.85)
	GameTime.clock = Callable()
	main.free()
	await process_frame
