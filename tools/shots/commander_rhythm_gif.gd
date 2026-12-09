extends SceneTree
## 적장 새 박자 gif (적장 위협 고치기 1~4, 12-09, 측정 가지 전용 — mid_identity_gif에서 나눔). 정예 하나 + 졸병 넷을 영웅 둘레에 세우고
## 진짜 두뇌로 싸우게 둔다. 영웅·정예는 죽지 않게 체력만 크게, 영웅은 2.5초 연타 → 3초 쉼 (연타 밀쳐내기가 보이게).
## godot --path . --resolution 720x1280 -s res://tools/shots/commander_rhythm_gif.gd -- <전장 id> <영웅 id> <적 .tres> <졸병 .tres> <출력 폴더> [초=16]
## 표시: h = 영웅이 맞음, w = 정예 예고 시작 (뒤에 예고 길이 0.0), g = 졸병 예고 시작.

const CROP := Vector2i(720, 960)
## gif 크기를 줄이려 절반으로 줄여 저장.
const SCALE := 0.5

var _hurt := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := StringName(args[0])
	var out: String = args[4]
	var seconds := float(args[5]) if args.size() > 5 else 16.0
	var tap := true
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, stage, StringName(args[1]))
	await _wait(6.0)  # 물결 알림 띠가 지나간 뒤
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 999999
	player.health.current = 999999
	player.hurt.connect(func(_amount: int) -> void: _hurt += 1)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var e := spawner.spawn_at(load(args[2]), spot + Vector2(150.0, -60.0))
	e.target = player
	e.health.max = 999999
	e.health.current = 999999
	var grunts: Array[Enemy] = []
	for off: Vector2 in [Vector2(-170, -40), Vector2(-60, -190), Vector2(80, 180), Vector2(-150, 150)]:
		var g := spawner.spawn_at(load(args[3]), spot + off)
		g.target = player
		g.health.max = 999999
		g.health.current = 999999
		grunts.append(g)
	var caster := player.get_node("SkillCaster") as SkillCaster
	if main.progress and main.progress.config:  # 강화 고르기 창이 끼지 않게 (이 판 사본만)
		var cfg := main.progress.config.duplicate() as RunConfig
		cfg.levels = null
		cfg.xp_base = 1000000000
		main.progress.config = cfg
	if not tap:
		caster.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅은 치지 않고 서 있는다 (적의 수가 끝까지 보이게)
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var t0 := Time.get_ticks_msec()
	var tap_next := t0
	var was_busy := false
	var was_hop := false
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		if posmod(Time.get_ticks_msec() - t0, 5500) < 2500 and Time.get_ticks_msec() >= tap_next:
			tap_next += 50
			caster.combo_tap()
		player.health.current = player.health.max  # 죽어 끝나는 화면 없이
		await RenderingServer.frame_post_draw
		shots.append(_grab())
		var busy := is_instance_valid(e) and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP
		var hop := is_instance_valid(e) and e.brain != null and e.brain.is_hopping()
		var gw := 0
		for g in grunts:
			gw += 1 if is_instance_valid(g) and g.attack and g.attack.state == EnemyAttack.State.WINDUP else 0
		var marks := ("h" if _hurt > 0 else "") + ("w%.2f" % e.attack._windup_total if busy and not was_busy else "") + ("g%d" % gw if gw > 0 else "")
		was_busy = busy
		was_hop = hop
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, marks])
		_hurt = 0
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("CT_GIF frames=%d" % shots.size())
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
