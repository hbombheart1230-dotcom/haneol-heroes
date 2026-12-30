extends SceneTree
## 38 점검: 영웅 기술 1·2·3단계를 적과 같은 자로 (그림 켬/끔). 적 없음. -- {OUT} <영웅> <기술 이름 번호,…-로>
const Meter := preload("res://tools/shots/zz_read_meter.gd")

var out := ""


func _initialize() -> void:
	process_frame.connect(func() -> void: GameTime.film_ms = 100000 + roundi(Engine.get_process_frames() * 1000.0 / 60.0))
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/read_hero_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	DifficultyList.get_default().all_open = true
	var main: Node = await ShotStage.open(self, &"manchuria_395", StringName(a[1]), 11)
	for i in 200:
		await process_frame
	var p := main.get_node("Player") as Player
	var c := p.get_node("SkillCaster") as SkillCaster
	(p.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var at := p.global_position
	RenderingServer.render_loop_enabled = false
	for slot: int in SkillCaster.Slot.values():
		var d0 := c.def_of(slot)
		if d0 == null:
			continue
		for spec in ["1", "2", "3"]:
			var cards := FxVolumeHero._build(main, p, c, slot, spec)
			for i in 150:
				await process_frame
			for x in sp.get_children():
				if x is Enemy:
					x.free()
			ShotStage.move_hero(main, at)
			p.facing = Vector2.UP
			c.aim.active = true
			c.aim.dir = Vector2.UP
			c.reset_cooldown(slot)
			for i in 10:
				await process_frame
			var d := c.def_of(slot)
			var m = Meter.new(self, main, null, p, out)
			m.begin("h_%s_%d_%s" % [a[1], slot, spec])
			c.cast(slot, 1.0)
			var props := {}
			var sc := SkillGrowthData.get_default().scaled_def(d)
			for q in sc.get_property_list():
				if q.usage & PROPERTY_USAGE_STORAGE and q.type in [TYPE_FLOAT, TYPE_INT] and ["radius", "length", "width", "range", "angle", "reach", "arc"].any(func(k: String) -> bool: return String(q.name).contains(k)):
					props[q.name] = sc.get(q.name)
			for i in 100:
				await process_frame
				m.shoot_hero()
			m.end("%s|%s|%s|%s|%s" % [d.display_name, SkillCaster.Slot.keys()[slot], spec, JSON.stringify(props), cards])
	print("[read] done")
	Meter.count_here(out, true)
	quit()
