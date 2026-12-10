extends SceneTree
## 적장 간격 전후 gif (사용자 12-10 "중장 셋이 겹쳐 몰매", 측정 가지 전용 — commander_rhythm_gif에서 나눔).
## 중간 우두머리 셋을 영웅 한쪽에 몰아 세우고 진짜 두뇌로 싸우게 둔다. 영웅·적은 죽지 않게 체력만 크게, 영웅은 2초 연타 → 2초 쉼.
## godot --path . --resolution 720x1280 -s res://tools/shots/commander_spacing_gif.gd -- <전장 id> <영웅 id> <적 .tres+적 .tres+…> <출력 폴더> [초=16] [on|off]
## 표시 (times.txt): d = 가장 가까운 두 적장 몸 틈(px), x = 적장 둘이 0.2초 안에 침, h = 영웅이 맞음.

const CROP := Vector2i(720, 960)
const SCALE := 0.5

var _hurt := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := StringName(args[0])
	var out: String = args[3]
	var seconds := float(args[4]) if args.size() > 4 else 16.0
	var on := args.size() <= 5 or args[5] != "off"
	var cs := (load("res://data/combat/commander_spacing.tres") as CommanderSpacingData).duplicate() as CommanderSpacingData
	cs.spread_on = on
	cs.stagger_on = on
	CommanderSpacing.override = cs
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, stage, StringName(args[1]))
	await _wait(6.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 999999
	player.health.current = 999999
	player.hurt.connect(func(_amount: int) -> void: _hurt += 1)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var list: Array[Enemy] = []
	var offs: Array[Vector2] = [Vector2(190, -40), Vector2(220, 30), Vector2(170, 90)]  # 한쪽에 몰아서 시작
	var paths := args[2].split("+")
	for i in paths.size():
		var e := spawner.spawn_at(load(paths[i]), spot + offs[i % offs.size()])
		e.target = player
		e.health.max = 999999
		e.health.current = 999999
		list.append(e)
	var caster := player.get_node("SkillCaster") as SkillCaster
	if main.progress and main.progress.config:
		var cfg := main.progress.config.duplicate() as RunConfig
		cfg.levels = null
		cfg.xp_base = 1000000000
		main.progress.config = cfg
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var t0 := Time.get_ticks_msec()
	var tap_next := t0
	var last := {}
	var last_strike := -9.0
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var now := float(Time.get_ticks_msec() - t0) / 1000.0
		if posmod(Time.get_ticks_msec() - t0, 4000) < 2000 and Time.get_ticks_msec() >= tap_next:
			tap_next += 60
			caster.combo_tap()
		player.health.current = player.health.max
		await RenderingServer.frame_post_draw
		shots.append(_grab())
		var best := INF
		var co := false
		for i in list.size():
			var a := list[i]
			if not is_instance_valid(a):
				continue
			for j in range(i + 1, list.size()):
				var b := list[j]
				if is_instance_valid(b):
					best = minf(best, a.global_position.distance_to(b.global_position) - a.body_radius * a.size_mult - b.body_radius * b.size_mult)
			var st: int = a.attack.state if a.attack else -1
			if st == EnemyAttack.State.RECOVER and int(last.get(a, -1)) == EnemyAttack.State.WINDUP:
				co = co or now - last_strike <= 0.2
				last_strike = now
			last[a] = st
		lines.append("%d d%.0f%s%s" % [Time.get_ticks_msec() - t0, best, "x" if co else "", "h" if _hurt > 0 else ""])
		_hurt = 0
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("CS_GIF frames=%d" % shots.size())
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var c := (img.get_size() / 2 - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.resize(int(CROP.x * SCALE), int(CROP.y * SCALE), Image.INTERPOLATE_BILINEAR)
	r.convert(Image.FORMAT_RGBA8)
	return r


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
