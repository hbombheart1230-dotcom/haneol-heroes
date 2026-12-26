extends SceneTree
## 유성의 작은 별이 떨어지는 틀 (32, 12-26): 많이 4장 + 유성우, 세로 화면 통째, 같은 씨앗. 쓴 뒤 0.1~1.05초 여덟 틀.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/meteor_fall_range.gd -- <out> <무대> <칸+칸>
## 칸: dash-many

const AT := [6, 14, 20, 27, 36, 45, 54, 63]  ## 쓴 뒤 틀
const SLOT := {"dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "tap": SkillCaster.Slot.TAP}


var slot := &"dash"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 3:
		_one(a[0], StringName(a[1]), a[2])
		return
	DirAccess.make_dir_recursive_absolute(a[0])
	for id in a[2].split("+"):
		var said: Array = []
		OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1280", "--fixed-fps", "60", "-s", "res://tools/shots/meteor_fall_range.gd", "--", a[0], a[1], id, "one"], said, true)
		for l in "\n".join(said).split("\n"):
			if l.contains("SCRIPT ERROR") or l.contains("[별]") or l.contains("Parse Error") or l.strip_edges().begins_with("at: _one"):
				print(l)
	quit()


func _cards(b: RunBuild, row: StringName, n: int) -> void:
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
		if u.get("row") == row and u.weight > 0.0 and u.mods[0].target == slot:
			for i in n:
				b.apply(u)
			return


func _one(out: String, stage: StringName, id: String) -> void:
	var whole := id
	slot = StringName(id.split("-")[0])
	id = id.split("-")[1]
	GameSettings.settings_path = OS.get_user_data_dir() + "/meteor_fall_range_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	var main: Node = await ShotStage.open(self, stage, &"sejong")
	for x in main.find_children("*", "Node", true, false):
		if x is StageHazards:
			x.process_mode = Node.PROCESS_MODE_DISABLED
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	spawner.max_alive = 99
	spawner.waves.phase = WaveRunner.Phase.BOSS
	var b: RunBuild = main.build
	SkillGrowthData.mode = 0 if id == "nfull" else 2
	SkillGrowthData.top_open = true
	_cards(b, &"many", 4)
	for u in b.hero.major_pool.upgrades:
		if String(u.id) == "major_shower":
			b.apply(u)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 260)
	ShotStage.move_hero(main, spot)
	FxLayer.numbers_hidden = true
	var boss := spawner.spawn_at(load("res://data/enemies/boss_general.tres"), spot + Vector2(0, -210))
	var chop: EnemyAttackData = boss.attack.patterns[0] if boss.attack and not boss.attack.patterns.is_empty() else boss.data.attack
	var foes: Array[Enemy] = [boss]
	for i in 20:
		foes.append(spawner.spawn_at(load("res://data/enemies/waegun_soldier.tres"), spot + Vector2.from_angle(i * 2.39996 - PI * 0.5) * (70.0 + 15.0 * i)))
	for e in foes:
		e.speed_mult = 0.0
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 30:
		await process_frame
	boss.attack = EnemyAttack.new(chop, 0.0)
	boss.attack.set_patterns([chop])
	VfxRng.seed_for_test(5)
	seed(5)
	player.facing = Vector2.UP
	player.set("_dash_start_pos", spot + Vector2(0, 200))
	caster.reset_cooldown(SLOT[String(slot)])
	caster.cast(SLOT[String(slot)], 1.0 if slot == &"charge" else 0.0)
	var sk: SkillDef = SkillGrowthData.get_default().scaled_def(b.hero.kit.get(slot))
	var strip := Image.create(270 * AT.size(), 480, false, Image.FORMAT_RGB8)
	for f in int(AT[-1]) + 1:
		await RenderingServer.frame_post_draw
		var k := AT.find(f)
		if k >= 0:
			var img := root.get_texture().get_image()
			img.resize(270, 480, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			strip.blit_rect(img, Rect2i(0, 0, 270, 480), Vector2i(270 * k, 0))
	strip.save_jpg("%s/%s_%s.jpg" % [out, stage, whole], 0.9)
	print("[별] %s 타수 %d 유성우 %d" % [whole, sk.get("beats"), sk.get("extra_stars")])
	for p in ["res://scripts/heroes/sejong/meteor_falls.gd", "res://tests/test_meteor_falls.gd", "res://tools/shots/meteor_fall_range.gd"]:
		if FileAccess.file_exists(p + ".uid"):
			print("[별] uid %s %s" % [p, FileAccess.get_file_as_string(p + ".uid").strip_edges()])
	quit()
