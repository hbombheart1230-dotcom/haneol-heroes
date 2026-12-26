extends SceneTree
## 반격 칼자국 낱장 (12-26): 영웅 × 막아 낸 적이 위·옆·아래. 더 가까이 선 다른 졸병 하나를 반대쪽에 둔다 (막은 적을 따라가나).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/parry_shot.gd -- <출력 폴더> <영웅+영웅|all>
## 파일: <영웅>.jpg = 세 줄(위·옆·아래) × 여덟 틀(쓴 뒤 틀 번호 AT). 장면마다 새로 띄운다.

const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]
const DIRS := {"up": Vector2(0, -170), "side": Vector2(-190, 0), "down": Vector2(0, 170)}
const AT := [2, 4, 7, 11, 15, 18, 21, 26]
const SIZE := 360


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 2 and a[2] in DIRS:
		_one(a[0], a[1], a[2])
	else:
		_all(a[0], HEROES if a.size() < 2 or a[1] == "all" else Array(a[1].split("+")))


func _all(out: String, heroes: Array) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for hero: String in heroes:
		var board := Image.create(SIZE * AT.size(), SIZE * DIRS.size(), false, Image.FORMAT_RGB8)
		var row := 0
		for way: String in DIRS:
			var said: Array = []
			var code := OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1280", "--fixed-fps", "60",
				"-s", "res://tools/shots/parry_shot.gd", "--", out, hero, way], said, true)
			var bad := Array("\n".join(said).split("\n")).filter(func(l: String) -> bool: return l.contains("SCRIPT ERROR") or l.begins_with("[반격]"))
			print("[판] %s %s 끝 %d %s" % [hero, way, code, " / ".join(bad.slice(0, 4))])
			var strip := Image.load_from_file("%s/%s_%s.png" % [out, hero, way])
			if strip:
				board.blit_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), Vector2i(0, SIZE * row))
				DirAccess.remove_absolute("%s/%s_%s.png" % [out, hero, way])
			row += 1
		board.save_jpg("%s/%s.jpg" % [out, hero], 0.88)
	quit()


func _one(out: String, hero: String, way: String) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/parry_shot_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	var main: Node = await ShotStage.open(self, &"hansan_1592", StringName(hero))
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.waves.phase = WaveRunner.Phase.BOSS
	for i in 200:
		await process_frame
	var at := player.global_position
	var foe := sp.spawn_at(load("res://data/enemies/waegun_captain.tres"), at + DIRS[way])
	var near := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), at + Vector2(110, 60))  # 더 가까운 딴 적
	for e: Enemy in [foe, near]:
		e.speed_mult = 0.0
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 40:
		await process_frame
	VfxRng.seed_for_test(5)
	seed(5)
	HitLog.cur = foe  # 이 적의 공격을 막아 냈다 (Enemy의 공격 틱과 같은 표시)
	player.register_evade()
	HitLog.cur = null
	for i in 24:  # 튕김 불꽃·멈춤이 걷힌 뒤
		await process_frame
	caster.open_counter(1.0)
	caster.cast(SkillCaster.Slot.COUNTER)
	var strip := Image.create(SIZE * AT.size(), SIZE, false, Image.FORMAT_RGB8)
	for f in range(1, int(AT[-1]) + 1):
		await RenderingServer.frame_post_draw
		if f in AT:
			var img := root.get_texture().get_image()
			var k := img.get_width() / root.get_visible_rect().size.x
			var c: Vector2 = root.get_canvas_transform() * at * k
			var half := img.get_width() * 0.22
			img = img.get_region(Rect2i(int(c.x - half), int(c.y - half), int(half * 2), int(half * 2)))
			img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			strip.blit_rect(img, Rect2i(0, 0, SIZE, SIZE), Vector2i(SIZE * AT.find(f), 0))
	strip.save_png("%s/%s_%s.png" % [out, hero, way])
	print("[반격] %s %s 칼자국 %d" % [hero, way, ParrySlash._live.size()])
	quit()
