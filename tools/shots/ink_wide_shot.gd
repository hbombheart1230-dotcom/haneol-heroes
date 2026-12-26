extends SceneTree
## 화폭 범위 낱장 (32, 12-26): 세로 화면 전체, 같은 씨앗, 같은 적. 칸 = n0·n2·n4 (넓게 장수), full (두 줄 다), L6·L9 (24판의 3·4단계).
## -- <out> <칸+칸> <전장>   파일: <전장>_<칸>.jpg = 쓴 뒤 다섯 순간, .txt = 타와 거리

const CELL := Vector2i(520, 440)
const GO := Vector2(0.82, 0.57)
const DIST := [Vector2(-150, -70), Vector2(-60, -70), Vector2(-45, 0)]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 3:
		_one(a[0], a[1], StringName(a[2]))
		return
	DirAccess.make_dir_recursive_absolute(a[0])
	for id: String in a[1].split("+"):
		for st: String in a[2].split("+"):
			var said: Array = []
			OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1280", "--fixed-fps", "60", "-s", "res://tools/shots/ink_wide_shot.gd", "--", a[0], id, st, "one"], said, true)
			print("\n".join(Array("\n".join(said).split("\n")).filter(func(l: String) -> bool: return l.contains("SCRIPT ERROR") or l.begins_with("[범위]")).slice(0, 6)))
	var uid := ResourceUID.create_id()
	print("[범위] uid " + ResourceUID.id_to_text(uid))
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
		if u.weight > 0.0 and not u.mods.is_empty() and u.mods[0].target == &"dash":
			for i in (SkillRows.full() if id == "full" else int(id.substr(1)) if id.begins_with("n") and u.id == &"ink_dmg" else 0):
				b.apply(u)
	if id == "full":
		for u in b.hero.major_pool.upgrades:
			if u.id == &"ink_splash":
				b.apply(u)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(-40, 300)
	ShotStage.move_hero(main, spot)
	FxLayer.numbers_hidden = true
	var foes: Array[Enemy] = [spawner.spawn_at(load("res://data/enemies/boss_general.tres"), spot + Vector2(120, -420))]
	for i in DIST.size():
		foes.append(spawner.spawn_at(load("res://data/enemies/waegun_soldier.tres"), spot + DIST[i]))
	for e in foes:
		e.speed_mult = 0.0
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 40:
		await process_frame
	var d := SkillGrowthData.get_default().scaled_def(player.hero.kit.dash) as InkBleedSkill
	VfxRng.seed_for_test(5)
	seed(5)
	ShotStage.move_hero(main, spot - GO * player.dash_distance * 0.5)
	player.facing = GO.normalized()
	var from: Array = foes.map(func(e: Enemy) -> float: return e.global_position.distance_to(player.global_position))
	var was: Array = foes.map(func(e: Enemy) -> int: return e.health.current)
	var took: Array = foes.map(func(_e: Enemy) -> int: return 0)
	caster.reset_cooldown(SkillCaster.Slot.DASH)
	player.request_dash(GO.normalized())
	await process_frame
	while player.is_dashing():
		await process_frame
	var auto := caster.cooldown_left(SkillCaster.Slot.DASH) > 0.05  # 내닫기로 저절로 나갔으면 한 번 더 쓰지 않는다
	if not auto:
		caster.cast(SkillCaster.Slot.DASH)
	var at: Array = [0.1, 0.33, 0.55, 1.5].map(func(t: float) -> int: return roundi(t * 60.0))
	var strip := Image.create(CELL.x * at.size(), CELL.y, false, Image.FORMAT_RGB8)
	for f in int(at[-1]) + 40:
		await RenderingServer.frame_post_draw
		if f in at:
			var img := root.get_texture().get_image()
			var k := img.get_width() / root.get_visible_rect().size.x
			var y := clampi(int((root.get_canvas_transform() * spot).y * k) - img.get_width() / 2, 0, img.get_height() - img.get_width())
			var w := int(img.get_width() * 0.96)
			img = img.get_region(Rect2i(int(img.get_width() * 0.04), y + int(img.get_width() * 0.44) - w * 440 / 1040, w, w * 440 / 520))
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
	var line := ("저절로 " if auto else "직접 ") + "%s %s 폭 %.0f 대장 %d 졸병 %d 맞음 %s 안 맞음 %s 화면 너비 %.0f" % [stage, id, d.width, took[0], took.slice(1).reduce(func(n: int, v: int) -> int: return n + v, 0), hit, miss, root.get_visible_rect().size.x / root.get_camera_2d().zoom.x]
	print("[범위] " + line)
	var fl := FileAccess.open("%s/%s_%s.txt" % [out, stage, id], FileAccess.WRITE)
	fl.store_line(line)
	quit()
