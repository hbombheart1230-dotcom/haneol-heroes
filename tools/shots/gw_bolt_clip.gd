extends SceneTree
## 광개토 낙뢰 영상 (27, 사용자 "그래픽 개선 좀 강력하게"): 만주에서 모으기 → 놓기 → 작은 벼락들 → 끝 큰 벼락 → 여운을 프레임으로.
## 같은 씨라 지금·새 안을 나란히 놓을 수 있다. 그리기 호출 수도 틀마다 재어 가운데·최대를 찍는다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/gw_bolt_clip.gd -- <출력 폴더> <start|grown> [안 이름]
##   start = 카드 없는 1단계, grown = 낙뢰 패 전부 + 모습 끝 단계. 줄: [bolt-clip] ... / [bolt-draws] base med max
## 안 이름은 GwStorm.look (새 그림이 있는 판에서만).

const CHARGE := 48  ## 모으는 틀
const AFTER := 215  ## 놓은 뒤 틀


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var grown := a.size() > 1 and a[1] == "grown"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/gw_bolt_clip_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	seed(4)
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	sp.waves.phase = WaveRunner.Phase.BOSS
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:  # 삼족오 같은 무대 장면이 가리지 않게
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	if grown:
		_cards(main.get("build") as RunBuild)
		caster.def_of(SkillCaster.Slot.CHARGE).vfx_level = 9
	if a.size() > 2:
		var storm: Script = load("res://scripts/heroes/gwanggaeto/gw_storm.gd") if ResourceLoader.exists("res://scripts/heroes/gwanggaeto/gw_storm.gd") else null
		if storm:
			storm.set("look", StringName(a[2]))
	for i in 11:
		var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, spot + Vector2.from_angle(TAU * i / 11.0 + 0.3) * (95.0 + (i * 53) % 170))
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 50:
		await process_frame
	var base := _draws()
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])  # 멈칫이 그림 틀 수대로 (느린 기계에서 한 틀에 지나가지 않게)
	var inp := caster.input
	inp.press(0, _now(), SkillInput.Source.GESTURE, caster.kit.gesture_hold_threshold)
	var draws: Array[int] = []
	for f in CHARGE + AFTER:
		clock[0] += 1000.0 / 60.0
		if f < CHARGE:
			inp._press_time = _now() - caster.kit.gesture_hold_threshold - inp.full_charge_time * minf(float(f) / (CHARGE - 8), 1.0) - 0.0005
		elif f == CHARGE:
			inp.release(0, _now())
			caster.reset_cooldown(SkillCaster.Slot.CHARGE)
			caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		await RenderingServer.frame_post_draw
		draws.append(_draws())
		var img := root.get_texture().get_image()
		img.save_png("%s/f_%03d.png" % [out, f])
		img.save_jpg("%s/j_%03d.jpg" % [out, f], 0.88)  # 받기 가볍게 (png는 영상으로만 묶이고 안 올라온다). 그림 검사(check)는 켜지 말 것: 낱장마다 본다
	var times := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	for f in draws.size():
		times.store_line("%d f" % roundi(f * 1000.0 / 60.0))
	times.close()
	var line := PackedStringArray()
	for d in draws:
		line.append(str(d))
	print("[bolt-frames] ", " ".join(line))
	var part := draws.slice(CHARGE)
	part.sort()
	print("[bolt-draws] base=%d med=%d max=%d" % [base, part[part.size() / 2], part[-1]])
	GameTime.clock = Callable()
	await process_frame
	quit()


func _cards(b: RunBuild) -> void:
	var pool: Array = []
	pool.append_array(b.hero.upgrade_pool.upgrades)
	pool.append_array(b.hero.major_pool.upgrades)
	for u: UpgradeDef in pool:
		if u and u.mods.any(func(m: Resource) -> bool: return m.target == &"charge"):
			for i in maxi(u.max_stacks, 1):
				b.apply(u)
			print("[bolt-clip] card ", u.id)


func _draws() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0
