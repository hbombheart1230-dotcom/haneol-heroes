extends SceneTree
## 탐침 (probe/sejong-ds-gif만): 세종 내닫기 톡 360도 + 문자탄 번짐 전후를 같은 장면에서 차례로 찍어 나란히.
## 전 = 원뿔 90 · 번짐 0, 후 = 원뿔 360 · 번짐 데이터 그대로. 적 무리 위쪽, 1.4초 평타 → 아래(적 반대쪽)로 내닫기.
## godot --path . --resolution 720x1280 -s res://tools/shots/sejong_ds_gif.gd -- <출력 폴더> [시간 배율=0.3] [날 프레임 폴더]

const CROP := Rect2i(0, 160, 720, 900)
const TILE := Vector2i(360, 450)
const VARIANTS := ["before", "after"]
const CLUMP := [Vector2(0, 0), Vector2(-55, 20), Vector2(55, 25), Vector2(-25, -45), Vector2(30, -50), Vector2(0, 55)]

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var scale := float(args[1]) if args.size() > 1 else 0.3
	var raw := args[2] if args.size() > 2 else out
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"sejong"
	GameSettings.stage_id = &"gyeongbokgung_1433"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	var atk := player.hero.attack
	var splash := atk.ranged_splash_radius
	var home := player.global_position
	var times := {}
	for v in VARIANTS:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [raw, v])
		atk.ranged_splash_radius = splash if v == "after" else 0.0
		caster.kit.dash_auto_cone_deg = 360.0 if v == "after" else 90.0
		for c in spawner.get_children():
			if c is Enemy:
				c.queue_free()
		player.global_position = home
		player.grant_invulnerability(9999.0)
		for i in 30:
			await physics_frame
		var at := home + Vector2(-130, -250)
		var st: StageTheme = load("res://data/stages/gyeongbokgung_1433.tres")
		var d: EnemyData = st.waves.waves[0].enemies[0]
		for off in CLUMP:
			var e := spawner.spawn_at(d, at + off)
			if e:
				e.speed_mult = 0.0
				e.set_physics_process(false)  # 공격도 안 함 (반격·회피가 끼어 전후가 흐려지지 않게)
				e.health.max = 400
				e.health.current = 400
		caster.reset_cooldown(SkillCaster.Slot.DASH)
		var cam := root.get_viewport().get_camera_2d()
		if cam:  # 카메라 고정 (내닫으면 따라가 적 무리·유성이 화면 밖으로 나가지 않게)
			var cg := cam.global_position
			cam.top_level = true
			cam.global_position = cg
			cam.set_process(false)
			cam.set_physics_process(false)
		VfxRng.seed_for_test(7)
		Engine.time_scale = scale
		var t := 0.0
		var lines: PackedStringArray = []
		var i := 0
		var dashed := false
		var peak := 0
		var peak_atk := 0
		while t < 2.6:
			if not dashed and t >= 1.4:
				dashed = true
				player.request_dash(Vector2(1, 1).normalized())  # 적 무리 반대쪽(오른쪽 아래)으로
			await RenderingServer.frame_post_draw
			var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			peak = maxi(peak, dc)
			if not dashed:
				peak_atk = maxi(peak_atk, dc)  # 평타만 (번짐 몫)
			var img := root.get_texture().get_image()
			var vk := img.get_width() / 720.0
			img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))).save_png(
				"%s/%s/f_%03d.png" % [raw, v, i])
			lines.append("%d" % roundi(t * 1000.0))
			i += 1
			await process_frame
			t += root.get_process_delta_time()
		Engine.time_scale = 1.0
		if cam:
			cam.top_level = false
			cam.set_process(true)
			cam.set_physics_process(true)
		var hurt := 0
		for c in spawner.get_children():
			if c is Enemy:
				hurt += 400 - (c as Enemy).health.current
		print("SJDS %s draw_peak_attack=%d draw_peak_all=%d clump_damage=%d" % [v, peak_atk, peak, hurt])
		times[v] = lines
		for k in 90:
			await process_frame
	atk.ranged_splash_radius = splash
	_compose(raw, out, times)
	quit()


func _compose(raw: String, out: String, times: Dictionary) -> void:
	var end := 1 << 30
	for v in VARIANTS:
		end = mini(end, int((times[v] as PackedStringArray)[-1]))
	DirAccess.make_dir_recursive_absolute(out + "/cmp")
	var lines: PackedStringArray = []
	var rows: Array[Image] = []
	var i := 0
	for t in range(0, end + 1, 40):
		var img := Image.create(TILE.x * 2 + 8, TILE.y, false, Image.FORMAT_RGB8)
		img.fill(Color(0.08, 0.08, 0.1))
		for j in VARIANTS.size():
			var v: String = VARIANTS[j]
			var ts: PackedStringArray = times[v]
			var best := 0
			for k in ts.size():
				if absi(int(ts[k]) - t) < absi(int(ts[best]) - t):
					best = k
			var f := Image.load_from_file("%s/%s/f_%03d.png" % [raw, v, best])
			if f:
				f.convert(Image.FORMAT_RGB8)
				f.resize(TILE.x, TILE.y)
				img.blit_rect(f, Rect2i(Vector2i.ZERO, TILE), Vector2i(j * (TILE.x + 8), 0))
		img.save_png("%s/cmp/f_%03d.png" % [out, i])
		lines.append("%d" % t)
		if t in [600, 1000, 1680, 1800] and rows.size() < 4:
			rows.append(img)
		i += 1
	FileAccess.open(out + "/cmp/times.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	if rows.is_empty():
		return
	var sheet := Image.create(rows[0].get_width(), (TILE.y + 6) * rows.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for r in rows.size():
		sheet.blit_rect(rows[r], Rect2i(Vector2i.ZERO, rows[r].get_size()), Vector2i(0, r * (TILE.y + 6)))
	sheet.save_png(out + "/a_sheet.png")
