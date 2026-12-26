extends SceneTree
## 화폭 범위 낱장 (32, 12-26): 세로 화면 전체, 같은 씨앗, 같은 적. 칸 = n0·n2·n4 (넓게 장수), full (두 줄 다), L6·L9 (24판의 3·4단계).
## -- <out> <칸+칸> <전장>   파일: <전장>_<칸>.jpg = 쓴 뒤 다섯 순간, .txt = 타와 거리

const CELL := Vector2i(360, 640)
const DIST := [90.0, 150.0, 210.0, 250.0, 290.0, 325.0, 350.0, 385.0, 410.0, 435.0, 458.0, 500.0]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 3:
		_one(a[0], a[1], StringName(a[2]))
		return
	DirAccess.make_dir_recursive_absolute(a[0])
	for id: String in a[1].split("+"):
		for st: String in a[2].split("+"):
			var said: Array = []
			OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1280", "--fixed-fps", "60", "-s", "res://tools/shots/canvas_range_shot.gd", "--", a[0], id, st, "one"], said, true)
			print("\n".join(Array("\n".join(said).split("\n")).filter(func(l: String) -> bool: return l.contains("SCRIPT ERROR") or l.begins_with("[범위]")).slice(0, 6)))
	quit()


func _one(out: String, id: String, stage: StringName) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/canvas_range_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	var main: Node = await ShotStage.open(self, stage, &"shin_saimdang")
	for x in main.find_children("*", "Node", true, false):
		if x is StageHazards or x is AllyShow or x is BattleEvent:
			x.process_mode = Node.PROCESS_MODE_DISABLED
			if x is AllyShow:
				(x as CanvasItem).visible = false
	SkillGrowthData.mode = 1
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	spawner.max_alive = 99
	spawner.waves.phase = WaveRunner.Phase.BOSS
	var b: RunBuild = main.build
	for u in b.hero.upgrade_pool.upgrades:
		if u.weight > 0.0 and not u.mods.is_empty() and u.mods[0].target == &"charge":
			for i in (u.max_stacks if id == "full" else int(id.substr(1)) if id.begins_with("n") and u.id == &"canvas_wide" else 0):
				b.apply(u)
	if id == "full":
		for u in b.hero.major_pool.upgrades:
			if u.id == &"major_twin":
				b.apply(u)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 260)
	ShotStage.move_hero(main, spot)
	FxLayer.numbers_hidden = true
	var foes: Array[Enemy] = [spawner.spawn_at(load("res://data/enemies/boss_general.tres"), spot + Vector2(0, -200))]
	for i in DIST.size() * 2:
		var d: float = DIST[i % DIST.size()]
		foes.append(spawner.spawn_at(load("res://data/enemies/waegun_soldier.tres"), spot + Vector2.from_angle(i * 2.4 + 0.5) * d))
	for e in foes:
		e.speed_mult = 0.0
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 40:
		await process_frame
	if id.begins_with("L"):
		player.hero.kit.charge.vfx_level = int(id.substr(1))
	var d := SkillGrowthData.get_default().scaled_def(player.hero.kit.charge) as CanvasSkill
	VfxRng.seed_for_test(5)
	seed(5)
	player.facing = Vector2.UP
	var from: Array = foes.map(func(e: Enemy) -> float: return e.global_position.distance_to(player.global_position))
	var was: Array = foes.map(func(e: Enemy) -> int: return e.health.current)
	var took: Array = foes.map(func(_e: Enemy) -> int: return 0)
	caster.reset_cooldown(SkillCaster.Slot.CHARGE)
	caster.cast(SkillCaster.Slot.CHARGE, 1.0)
	var last := d.delay
	var at: Array = [0.12, last * 0.6, last + 0.05, last + 0.17, last + 0.4].map(func(t: float) -> int: return roundi(t * 60.0))
	var strip := Image.create(CELL.x * at.size(), CELL.y, false, Image.FORMAT_RGB8)
	for f in int(at[-1]) + 40:
		await RenderingServer.frame_post_draw
		if f in at:
			var img := root.get_texture().get_image()
			img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			strip.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * at.find(f), 0))
		for i in foes.size():
			if is_instance_valid(foes[i]):
				took[i] += maxi(was[i] - foes[i].health.current, 0)
				was[i] = foes[i].health.current
	strip.save_jpg("%s/%s_%s.jpg" % [out, stage, id], 0.88)
	var hit := []
	var miss := []
	for i in range(1, foes.size()):
		(hit if took[i] > 0 else miss).append(roundi(from[i]))
	hit.sort()
	miss.sort()
	var line := "[범위] %s %s 반경 %.0f 짧게 %.0f 대장 %d 졸병 %d 맞음 %s 안 맞음 %s 화면 너비 %.0f" % [stage, id, d.radius_for(1.0), d.radius_for(0.0), took[0], took.slice(1).reduce(func(n: int, v: int) -> int: return n + v, 0), hit, miss, root.get_visible_rect().size.x / root.get_camera_2d().zoom.x]
	print(line)
	var fl := FileAccess.open("%s/%s_%s.txt" % [out, stage, id], FileAccess.WRITE)
	fl.store_line(line)
	quit()
