extends SceneTree
## 세종 변형 견줌 (32): 완성 / 쓸어버리기 / 몰아치기를 같은 자리·같은 적으로 한 번씩. 720px 네모 jpg.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/form_sj_clip.gd -- <out 폴더> [무대=manchuria_395] [졸병 수=14] [기술=tap|dash|charge|counter] [센 적=boss_general]
## 0 ms = 정음진은 고리가 끝나는 때, 유성은 별이 땅에 닿는 때, 성좌진은 마지막 별이 박힌 때 (다 모아 놓음).
## 파일 <모드>_<마무리 뒤 ms>.jpg, times.txt ("<모드> <ms> draws N").

const MODES := ["full", "sweep", "focus"]
const FIRES := {"tap": 70, "dash": 70, "charge": 250, "counter": 330}  ## 이 틀에 마무리 (그림 이름의 0 ms)
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const CAST := {"tap": 0, "dash": 55}
const AUTO := {"tap": &"glyph_burst", "dash": &"orbit_stars", "charge": &"star_redraw", "counter": &"sundial_shade"}
const PROPS := {"tap": [&"gale_ratio", &"stamp_ratio"], "dash": [&"rain_ratio", &"dive_ratio"], "charge": [&"pop_ratio", &"gather_ratio"], "counter": [&"turn_ratio", &"stab_ratio"]}
const RATIO := {"tap": [1.5, 4.0], "dash": [0.82, 1.8], "charge": [5.2, 7.2], "counter": [0.6, 0.55]}


func _initialize() -> void:
	_run()


func _lost(foes: Array[Enemy]) -> int:
	return foes.reduce(func(n: int, e: Enemy) -> int: return n + e.health.max - e.health.current, 0)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage: StringName = StringName(a[1]) if a.size() > 1 else &"manchuria_395"
	var crowd := int(a[2]) if a.size() > 2 else 14
	var slot: String = a[3] if a.size() > 3 else "tap"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/form_sj_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, stage, &"sejong")
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var soldier: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var b: RunBuild = main.build
	for row in [&"wide", &"many"]:  # 두 줄 다 채움
		var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == StringName(slot))[0] as UpgradeDef
		for i in SkillRows.full():
			b.apply(c)
	var burst := b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == AUTO[slot])[0] as UpgradeDef
	b.apply(burst)
	for i in 240:
		await process_frame
	var lines := PackedStringArray()
	var sk := b.hero.kit.get(slot) as SkillDef
	var fire: int = FIRES[slot]
	var go: int = CAST.get(slot, 0)
	if sk is ConstellationSkill:
		go = fire - 3 - roundi((sk as ConstellationSkill).star_step * 60.0 * ((sk as ConstellationSkill).star_count(1.0) - 1))
		print("[글] 별 %d" % (sk as ConstellationSkill).star_count(1.0))
	if sk is SundialSkill:
		var su := sk as SundialSkill
		go = fire - roundi((su.vfx_impact.piece_sweep * (maxi(su.sweeps, 1) + su.more_sweeps) + SundialFormData.get_default().wait) * 60.0)
		print("[글] 바퀴 %d" % (maxi(su.sweeps, 1) + su.more_sweeps))
	for mode: String in MODES:
		sk.set(PROPS[slot][0], RATIO[slot][0] if mode == "sweep" else 0.0)
		sk.set(PROPS[slot][1], RATIO[slot][1] if mode == "focus" else 0.0)
		for g in [Enemy.GROUP, OrbitGlyphs.GROUP, &"hero_orbit_stars"]:
			for n in get_nodes_in_group(g):
				n.queue_free()
		await process_frame
		var boss := spawner.spawn_at(load("res://data/enemies/%s.tres" % (a[4] if a.size() > 4 else "boss_general")), player.global_position + Vector2(0, -150))
		var foes: Array[Enemy] = [boss]
		for i in crowd:
			foes.append(spawner.spawn_at(soldier, player.global_position + Vector2(0, -150) + (Vector2.from_angle(i * 2.4 + 0.3) * lerpf(95.0, 300.0, sqrt(i / maxf(crowd - 1, 1))) if slot in ["charge", "counter"] else Vector2.from_angle(TAU * i / float(crowd) + 0.3) * (130.0 + 75.0 * (i % 2)))))
		for e in foes:
			e.speed_mult = 0.0
			e.health.max = 9999999
			e.health.current = 9999999
		if slot == "charge" or slot == "counter":
			for e in foes:
				e.set_physics_process(false)  # 긴 기술: 대장이 달려들어 자리가 바뀌지 않게
		player.facing = Vector2.UP
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		for f in fire + (180 if slot == "counter" else 120):
			if f == fire + (63 if slot == "charge" else 0) and slot in ["charge", "counter"]:  # 튕기고 멎는 것이 보이게
				for e in foes.slice(1):
					e.set_physics_process(true)
			if f == go:
				caster.reset_cooldown(SLOTS[slot])
				caster.cast(SLOTS[slot], 1.0 if slot == "charge" else 0.0)
			if f == fire and slot == "tap":
				var rings := get_nodes_in_group(OrbitGlyphs.GROUP).filter(func(o: OrbitGlyphs) -> bool: return not o.show_only)
				print("[글] %s 고리 %d" % [mode, rings.size()])
				for e in foes:
					e.health.current = e.health.max
				var ring := rings[0] as OrbitGlyphs
				ring.end_now()
			await RenderingServer.frame_post_draw
			var ms := int((f - fire) * 1000.0 / 60.0)
			lines.append("%s %d draws %d" % [mode, ms, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			var ms0 := roundi((f - go) * 1000.0 / 60.0)  # 해시계는 누른 때부터 (판이 도는 동안도)
			if (slot == "counter" and f >= go + 48 and (f - go) % 6 == 0) or f == fire - 6 or (f >= fire and ((f - fire) % 5 == 0 or (slot == "dash" and f - fire in range(22, 44, 2)) or (slot == "charge" and f - fire in range(66, 90, 2)))):  # 꽂히는 때는 촘촘히
				var img := root.get_texture().get_image()
				var k := img.get_width() / root.get_visible_rect().size.x
				var at := root.get_canvas_transform() * (player.global_position + Vector2(0, -85.0 if slot == "counter" else -150.0)) * k
				var side := img.get_width()
				img.get_region(Rect2i(0, clampi(int(at.y) - side / 2, 0, img.get_height() - side), side, side)).save_jpg("%s/%s_%s.jpg" % [out, mode, ("%04d" % ms0) if slot == "counter" else ("%04d" % ms) if f >= fire else "before"], 0.9)
		print("[글] %s 대장 -%d 졸병 합 -%d (%d명)" % [mode, _lost(foes.slice(0, 1)), _lost(foes.slice(1)), crowd])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
