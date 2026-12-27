extends SceneTree
## 해룡참 많이 낱장 (32): 넓게·많이 장 수마다(SETS) 한 번씩, 어려움 단계. 대장 하나 + 졸병 열, 영웅 둘레 680px. 셋째 인자 empty = 멀리 있는 졸병 하나만.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/braid_clip.gd -- <out 폴더> [무대]. 한 벌 = 틀 SHOTS장 (쓰는 틀부터).
## 줄 (times.txt): "<벌> <틀> draws N process_ms M"

const CROP := 680
const SHOTS := 30
const SETS := ["0.0", "2.0", "4.0", "0.4", "4.4"]  ## 넓게.많이 장 수 (다섯째 인자부터 바꿀 수 있음)


func _initialize() -> void:
	_run()


func _clear() -> void:
	for c in get_nodes_in_group(Enemy.GROUP):
		c.queue_free()


func _put(b: RunBuild, row: StringName, times: int) -> void:
	var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == &"tap")[0] as UpgradeDef
	for i in times:
		b.apply(c)


func _spawn(spawner: EnemySpawner, d: EnemyData, at: Vector2) -> void:
	var e := spawner.spawn_at(d, at)
	if e:
		e.speed_mult = 0.0
		e.health.max = 9999999
		e.health.current = 9999999
		e.process_mode = Node.PROCESS_MODE_DISABLED


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage: StringName = StringName(a[1]) if a.size() > 1 else &"hansan_1592"
	var empty := a.size() > 2 and a[2] == "empty"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var b: RunBuild = main.build
	player.grant_invulnerability(9999.0)
	for n in [player.get_node_or_null("AutoAttack"), main.get_node_or_null("TouchController")]:
		if n:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var soldier: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in 240:
		await process_frame
	SkillGrowthData.mode = 1
	var tap := b.target_of(&"tap") as HaeryongSkill
	var first := {}
	for p in tap.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			first[p.name] = tap.get(p.name)
	var sets: Array = SETS
	if a.size() > 4:
		sets = Array(a[4].split("-"))
	var lines := PackedStringArray()
	var shots: Array[Image] = []
	for k in sets.size():
		for p in first:  # 패 0장으로 되돌리고 이 벌의 장 수만큼
			tap.set(p, first[p])
		tap.set_meta(&"wide", 0)
		tap.set_meta(&"many", 0)
		_put(b, &"wide", int(sets[k].split(".")[0]))
		_put(b, &"many", int(sets[k].split(".")[1]))
		if sets[k].split(".").size() > 2:  # 셋째 자리 있으면 변형까지: 1 = 부서지는 용, 2 = 무는 용 (4.4.1)
			for u: UpgradeDef in b.hero.major_pool.upgrades:
				if u.id == (&"major_whirl" if sets[k].split(".")[2] == "2" else &"sign_storm"):
					b.apply(u)
		_clear()
		await process_frame
		_spawn(spawner, load("res://data/enemies/boss_general.tres"), player.global_position + Vector2(40, -190) * (1.0 if not empty else 4.0))
		for i in (0 if empty else 10):
			_spawn(spawner, soldier, player.global_position + Vector2.from_angle(TAU * i / 10.0) * (150.0 + 60.0 * (i % 2)))
		for i in 40:
			await process_frame
		player.facing = Vector2.UP
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		caster.reset_cooldown(SkillCaster.Slot.TAP)
		caster.cast(SkillCaster.Slot.TAP, 0.0)
		var found := -1
		for f in SHOTS:
			await RenderingServer.frame_post_draw
			if found < 0:
				for nd in root.find_children("*", "", true, false):
					if nd is YiDragonBraid:
						found = (nd as YiDragonBraid).n
				if found >= 0 or f == 4:
					lines.append("0 set %s beats %d braid_n %d (-1 = lone dragon)" % [sets[k], tap.beats, found])
			var img := root.get_texture().get_image()
			var at := root.get_canvas_transform() * player.global_position * (img.get_width() / root.get_visible_rect().size.x)
			var side := int(CROP * img.get_width() / 720.0)
			var o := Vector2i(clampi(int(at.x) - side / 2, 0, img.get_width() - side), clampi(int(at.y - side * 0.62), 0, img.get_height() - side))
			shots.append(img.get_region(Rect2i(o, Vector2i(side, side))))
			lines.append("%d %s draws %d process_ms %.3f" % [roundi(f * 1000.0 / 60.0), sets[k], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
		for i in 40:
			await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
