extends SceneTree
## 세종 패를 켠 기술 하나를 제 속도로 6초 (패 v4): 넓게 3 + 많이 3 + 변형 하나, 4단계. 움직임 보기용 (60틀).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/sejong_cards_clip.gd -- <out 폴더> <tap|dash|charge|counter> <a|b>
## a·b = 변형 둘 중 하나. f_000.png ~ f_359.png + times.txt. 20틀에 한 번 쓴다 (tap·dash는 200틀에 한 번 더).

const CARDS := {"tap": ["jeong_wide*3", "jeong_dmg*3"], "dash": ["meteor_wide*3", "meteor_dmg*3"], "charge": ["star_dmg*3", "star_more*3"], "counter": ["sundial_long*3", "sundial_again*3"]}
const FORMS := {"tap": ["glyph_burst", "jeong_echo"], "dash": ["orbit_stars", "major_shower"], "charge": ["major_big_dipper", "star_redraw"], "counter": ["major_stopped", "sundial_shade"]}
const SLOT := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const FRAMES := 360


func _initialize() -> void:
	_run()


func _card(id: String) -> UpgradeDef:
	for f in ["", "_major"]:
		for u: UpgradeDef in (load("res://data/upgrades/sejong%s.tres" % f) as UpgradePool).upgrades:
			if String(u.id) == id:
				return u
	return null


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/sjcc_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(3)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	player.facing = Vector2.UP
	var slot: String = a[1]
	var foes: Array[Enemy] = []
	for i in 14:
		var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		d.xp = 0
		var e := spawner.spawn_at(d, spot + Vector2(0, -150) + Vector2.RIGHT.rotated(TAU * i / 14.0 + 0.2) * [70.0, 120.0, 170.0, 215.0, 265.0][i % 5])
		e.target = null
		e.health.max = 9999999
		e.health.current = 9999999
		foes.append(e)
	for i in 60:
		await process_frame
	var sk := caster.def_of(SLOT[slot])
	for set_v: String in CARDS[slot] + [FORMS[slot][1 if a.size() > 2 and a[2] == "b" else 0]]:
		var part := set_v.split("*")
		for n in int(part[1]) if part.size() > 1 else 1:
			for m: StatMod in _card(part[0]).mods:
				var old: Variant = sk.get(m.property)
				sk.set(m.property, m.apply_to(old))
				if m.scale_with != &"":
					sk.set(m.scale_with, StatMod.scaled(sk.get(m.scale_with), float(old), float(sk.get(m.property))))
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = 2
	while GrowthStep.stage(sk.vfx_level) < 4 and sk.vfx_level < 30:
		sk.vfx_level += 1
	VfxRng.seed_for_test(9)
	seed(9)
	var times := FileAccess.open(a[0] + "/times.txt", FileAccess.WRITE)
	for f in FRAMES:
		if f == 20 or (f == 200 and slot in ["tap", "dash"]):
			caster.reset_cooldown(SLOT[slot])
			if slot == "counter":
				caster.on_evade()
			caster.cast(SLOT[slot], 1.0)
			for e in foes:  # 맞은 뒤에는 걸어온다 (느려짐·멈춤·밀림이 보이게)
				if is_instance_valid(e):
					e.target = player
		for e in foes:
			if is_instance_valid(e) and e.attack:
				e.attack.hold_left = 1.0  # 치지는 않는다
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [a[0], f])
		times.store_line("%d f" % roundi(f * 1000.0 / 60.0))
	times.close()
	print("SJCC %s %s done" % [slot, a[2] if a.size() > 2 else "a"])
	quit()
