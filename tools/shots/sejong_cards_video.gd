extends SceneTree
## 패 v4 세종 영상용 (12-24, card_v4_video_yi 본): 칸 하나 = 폴더 하나(f_000.png… + times.txt), 러너가 칸마다 mp4로 만든다. 30틀/초, 영웅 둘레 540x460.
## 숫자·적 공격 끔, 칸마다 같은 씨·같은 적 자리. 세종 기술은 길어서(성좌진 5.5초, 해시계 4.5초) 기술마다 길이가 다르다 — 적을 걷게 하는 것은 해시계뿐 (느려짐·멈춤이 보이게).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/sejong_cards_video.gd -- <출력> <기술:패id 또는 기술:none:장수:모습 단계 값> …

const FRAMES := {"tap": 210, "dash": 240, "charge": 330, "counter": 270}
const EVERY := 2
const CASTS := {"tap": [6], "dash": [6, 130], "charge": [6], "counter": [6]}
const CROP := Rect2i(0, 250, 540, 460)
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/sj_video_v4_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	for i in range(1, a.size()):
		await _one(a[0], a[i])
	quit()


func _one(out: String, spec: String) -> void:
	var parts := spec.split(":")
	seed(4)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	FxLayer.numbers_hidden = true  # 피해 숫자 끔 (판 그림)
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
	for u: UpgradeDef in build.hero.upgrade_pool.upgrades + build.hero.major_pool.upgrades:
		if String(u.id) == parts[1]:
			for i in (int(parts[2]) if parts.size() > 2 else 1):
				build.apply(u)
	player.facing = Vector2.RIGHT
	SkillGrowthData.mode = -1
	SkillGrowthData.top_open = true
	caster.def_of(SLOTS[parts[0]]).vfx_level = int(parts[3])
	var foes: Array[Enemy] = []
	for i in 9:
		var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, spot + Vector2.from_angle(TAU * i / 9.0 + 0.3) * (90.0 + 34.0 * (i % 5)))
		e.target = null
		if parts[0] != "counter":
			e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
		foes.append(e)
	for i in 40:
		await process_frame
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	var dir := "%s/%s-%s%s" % [out, parts[0], parts[1], "-d" + parts[4] if parts.size() > 4 else ""]  # 다섯째 = 성좌진을 끌어 겨누는 쪽 (도)
	DirAccess.make_dir_recursive_absolute(dir)
	var times := PackedStringArray()
	var draws := []
	for f in int(FRAMES[parts[0]]) + int(OS.get_environment("HH_SJ_TAIL")):  # HH_SJ_TAIL = 끝까지 보이게 더 찍는 칸
		clock[0] += 1000.0 / 60.0
		if f in CASTS[parts[0]]:
			if parts[0] == "dash":
				player.set("_dash_start_pos", player.global_position + Vector2(-260, 60))
			elif parts[0] == "counter":
				caster.on_evade()
				for e in foes:
					e.target = player
			if parts.size() > 4:
				caster.aim.active = true
				caster.aim.steered = true
				caster.aim.power = 0.5
				caster.aim.dir = Vector2.from_angle(deg_to_rad(float(parts[4])))
			caster.cast(SLOTS[parts[0]], 1.0 if parts[0] == "charge" else 0.0, 1.0, 0.0)
		if parts[0] == "counter":
			for e in foes:
				if is_instance_valid(e) and e.attack:
					e.attack.hold_left = 1.0
		await RenderingServer.frame_post_draw
		draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if f % EVERY == 0:
			root.get_texture().get_image().get_region(CROP).save_png("%s/f_%03d.png" % [dir, times.size()])
			times.append("%d" % roundi(f * 1000.0 / 60.0))
	var t := FileAccess.open(dir + "/times.txt", FileAccess.WRITE)
	t.store_string("\n".join(times))
	t.close()
	print("[sj-video] %s %d 그리기 호출 (30칸마다 가장 많은 것) %s" % [spec, times.size(), range(0, draws.size(), 30).map(func(i: int) -> int: return draws.slice(i, i + 30).max())])
	GameTime.clock = Callable()
	main.free()
	await process_frame
