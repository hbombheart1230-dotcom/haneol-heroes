extends SceneTree
## 순신 칼바람(charge)·울돌목(counter) 그림 점검 (12-27 32 한 붓): 한 판에서 한 번 쓰고 앞 부채를 잘라 낸 프레임을 남긴다.
## godot --fixed-fps 60 --resolution 720x1280 -s res://tools/shots/yi_brush_shot.gd -- <출력 폴더> <무대 id> <charge|counter|aim> <넓게 장> <많이 장> [프레임=70] [안=a|b] [적 수=16]
## aim = 칼바람 기 모으는 중 표시만 (놓지 않음). 안 a = 330/125…510/101 (표 그대로), 안 b = 360/100…540/82 (칼바람만, 시험용).
## 출력: <폴더>/f_000.png … (영웅 앞 720×720), [ybs] 줄에 그리기 호출 최대·평균.

const SOLDIER := "res://data/enemies/waegun_soldier.tres"


func _initialize() -> void:
	_run()


func _rows(b: RunBuild, slot: StringName, wide: int, many: int) -> void:
	for row in [&"wide", &"many"]:
		if (wide if row == &"wide" else many) <= 0:
			continue
		var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
		for i in (wide if row == &"wide" else many):
			b.apply(c)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var which := StringName(a[2])
	var wide := int(a[3])
	var many := int(a[4])
	var frames := int(a[5]) if a.size() > 5 else 70
	var opt := String(a[6]) if a.size() > 6 else "a"
	var foes := int(a[7]) if a.size() > 7 else 16  # 0 = 적 없는 바닥
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_ybs_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(5)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	spawner.active = false
	player.grant_invulnerability(9999.0)
	player.health.max = 99999
	player.health.current = 99999
	for n in ["AutoAttack"]:
		var nd := player.get_node_or_null(n)
		if nd:
			nd.process_mode = Node.PROCESS_MODE_DISABLED
	var tc := main.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 240:
		await process_frame
	for c in get_nodes_in_group(Enemy.GROUP):
		c.queue_free()
	await process_frame
	var slots := {&"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER, &"aim": SkillCaster.Slot.CHARGE}
	_rows(main.build, &"charge" if which == &"aim" else which, wide, many)
	if opt == "b" and which != &"counter":
		var cd := caster.def_of(SkillCaster.Slot.CHARGE)
		cd.set("stage_reach", PackedFloat32Array([360, 400, 445, 490, 540]))
		cd.set("stage_deg", PackedFloat32Array([100, 95, 90, 86, 82]))
		cd.set("range_end", 540.0)
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	var data: EnemyData = load(SOLDIER)
	for i in foes:  # 앞 부채 안에 흩어 둔 적 (영웅 앞 120~560px)
		var r := 130.0 + 440.0 * fposmod(i * 0.618, 1.0)
		var ang := -PI * 0.5 + deg_to_rad(-48.0 + 96.0 * fposmod(i * 0.382 + 0.1, 1.0))
		var e := spawner.spawn_at(data, player.global_position + Vector2.from_angle(ang) * r)
		if e:
			e.speed_mult = 0.0
			e.health.max = 9999999
			e.health.current = 9999999
	var foe_far := 0.0  # 영웅 발에서 가장 먼 적까지 화면 px (그림 비교용: 획 끝 ÷ 이 값 ≥ 0.9)
	var hp := player.get_global_transform_with_canvas().origin
	for c in get_nodes_in_group(Enemy.GROUP):
		foe_far = maxf(foe_far, (c.get_global_transform_with_canvas().origin - hp).length())
	print("[ybs] hero_px=%s foe_far_px=%.0f radius_world=%.0f" % [hp, foe_far, caster.def_of(SkillCaster.Slot.CHARGE).get("radius")])
	var mx := 0.0
	var sum := 0.0
	var lines := PackedStringArray()
	for f in frames:
		if which == &"aim":  # 놓지 않고 꾹 눌러 오른쪽으로 끌며 조준 (charge_aim_shot.gd와 같음)
			if f == 3:
				caster.on_press(7, Time.get_ticks_usec() / 1_000_000.0)
			player.set_move_input(Vector2.UP)
		elif f == 20:
			caster.reset_cooldown(slots[which])
			caster.cast(slots[which], 1.0)
		await RenderingServer.frame_post_draw
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if f >= 20:
			mx = maxf(mx, dc)
			sum += dc
		var img := root.get_texture().get_image()
		var c := Vector2i(player.get_global_transform_with_canvas().origin + Vector2(0, -230))
		var r := Rect2i(c - Vector2i(360, 360), Vector2i(720, 720)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_png("%s/f_%03d.png" % [out, f])
		lines.append("%d %s" % [roundi(f * 1000.0 / 60.0), "s" if f == 20 else ""])
		await process_frame
	var tf := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	tf.store_string("\n".join(lines))
	tf.close()
	print("[ybs] %s wide=%d many=%d draws max=%d mean=%.0f" % [which, wide, many, mx, sum / maxf(frames - 20, 1)])
	quit()
