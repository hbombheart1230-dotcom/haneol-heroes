extends SceneTree
## 패 v4 영웅 영상용 (순신 포함, 12-24): 기술마다 정한 시각에 여러 번 쓴다 (세 번째마다·되짚기·미끄러짐이 보이게), 30틀/초로 3초. 숫자 끔·적 공격 끔. 패마다 같은 씨·같은 적 자리라 나란히 놓을 수 있다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/card_v4_clip.gd -- <출력> <영웅> <기술:패id 또는 기술:none[:장수[:적 id]]> …  (적 id = 졸병 대신 그 적 하나를 영웅 바로 뒤에, - = 졸병. 다섯째 = 모습 단계 값 vfx_level: 26과 같은 단계로 견줄 때. 여섯째 = 몇 틀마다, 일곱째 = 몇 틀까지, 여덟째 = side면 위쪽에 옆 무리 다섯)

const FRAMES := 180
const EVERY := 2
## 기술마다 쓰는 틀 (3초 = 180틀): 해룡참 세 번째마다 / 파도격 되짚기 4초 안 / 울돌목 두 번
const CASTS := {"tap": [6, 50, 94], "dash": [6, 60], "charge": [6], "counter": [6, 70]}
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/yi_video_v4_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	for i in range(2, a.size()):
		await _one(a[0], StringName(a[1]), a[i])
	quit()


func _one(out: String, hero: StringName, spec: String) -> void:
	var parts := spec.split(":")
	seed(4)
	var main: Node = await ShotStage.open(self, {&"yi_sun_sin": &"hansan_1592", &"gwanggaeto": &"manchuria_395", &"sejong": &"gyeongbokgung_1433"}.get(hero, &"chochungdo"), hero)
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
			if String(u.id) == "major_tide":  # 짝이 켜는 큰 변형 (물살): 짝 자료를 켠다
				SynergyState.active.append(load("res://data/upgrades/synergies/yi_sun_sin_tide_form.tres") as SynergyDef)
	player.facing = Vector2.RIGHT
	if parts.size() > 8:  # 아홉째 = 멀리서 (배율 k): 카메라를 멈춰 두고 내닫는 길의 처음과 끝이 가운데 오게 (12-25)
		var cam := root.get_camera_2d()
		if cam:
			cam.top_level = true
			cam.position_smoothing_enabled = false
			cam.zoom = Vector2.ONE / float(parts[8])
			cam.global_position = spot + Vector2(250.0, 110.0)
	var one := parts.size() > 3 and parts[3] != "-"
	var foe := parts[3] if one else "waegun_soldier"
	SkillGrowthData.mode = -1
	SkillGrowthData.top_open = true
	if parts.size() > 4:
		caster.def_of(SLOTS[parts[0]]).vfx_level = int(parts[4])
	for i in (1 if one else 9):
		var d := load("res://data/enemies/%s.tres" % foe).duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, spot + (Vector2(20, -46) if one else Vector2.from_angle(TAU * i / 9.0 + 0.3) * (90.0 + 34.0 * (i % 5))))
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in (5 if parts.size() > 7 and parts[7] == "side" else 0):
		var g := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		g.xp = 0
		var o := sp.spawn_at(g, spot + Vector2(-90 + 45 * i, -385 - 50 * (i % 2)))
		o.target = null
		o.attack = null
		o.health.max = 9999999
		o.health.current = 9999999
	for i in 40:
		await process_frame
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	var most := 0
	for f in (int(parts[6]) if parts.size() > 6 else FRAMES):
		clock[0] += 1000.0 / 60.0
		if f in CASTS[parts[0]]:
			if parts[0] == "dash" and f > 6:  # 두 번째 내닫기는 다른 쪽으로 (되짚기: 지난 길이 새 길과 겹치지 않게)
				player.facing = Vector2.from_angle(deg_to_rad(55.0))
			if parts[0] == "dash":
				player.set("_dash_start_pos", player.global_position + Vector2(-260, 60))
			caster.cast(SLOTS[parts[0]], 1.0 if parts[0] == "charge" else 0.0, 1.0, 0.0)
		await RenderingServer.frame_post_draw
		most = maxi(most, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if f % (int(parts[5]) if parts.size() > 5 else EVERY) == 0:
			root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [out, spec.replace(":", "-"), f], 0.88)
	print("[card-v4] %s draws_max=%d" % [spec, most])
	GameTime.clock = Callable()
	main.free()
	await process_frame
