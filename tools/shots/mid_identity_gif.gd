extends SceneTree
## 중간·정예 '한 수' 전후 gif (build/plan/boss_identity_options.md). 그 전장 실제 main 장면에 적 하나를 영웅 옆에 세우고
## 진짜 두뇌로 싸우게 둔 채 칸을 찍는다 (영웅은 죽지 않게 체력만 크게). frames_to_gif.py가 gif로.
## godot --path . --resolution 720x1280 -s res://tools/shots/mid_identity_gif.gd -- <전장 id> <영웅 id> <적 .tres> <출력 폴더> [초=12] [tap]
## tap: 영웅이 50ms마다 평타 (방패에 막히는 '막힘' 글자를 보이려고). 표시: h = 영웅이 맞음, w = 적 예고 시작, j = 적 뛰기 시작.

const CROP := Vector2i(720, 960)
## gif 크기를 줄이려 절반으로 줄여 저장.
const SCALE := 0.5

var _hurt := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := StringName(args[0])
	var out: String = args[3]
	var seconds := float(args[4]) if args.size() > 4 else 12.0
	var tap := args.size() > 5 and args[5] == "tap"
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
	var e := spawner.spawn_at(load(args[2]), spot + (Vector2(160.0, -40.0) if tap else Vector2(40.0, -300.0)))
	e.target = player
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
		if tap and Time.get_ticks_msec() >= tap_next:
			tap_next += 50
			caster.combo_tap()
		player.health.current = player.health.max  # 죽어 끝나는 화면 없이
		await RenderingServer.frame_post_draw
		shots.append(_grab())
		var busy := is_instance_valid(e) and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP
		var hop := is_instance_valid(e) and e.brain != null and e.brain.is_hopping()
		var marks := ("h" if _hurt > 0 else "") + ("w" if busy and not was_busy else "") + ("j" if hop and not was_hop else "")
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
	print("MID_GIF frames=%d" % shots.size())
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
