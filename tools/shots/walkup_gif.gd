extends SceneTree
## 걸으며 하는 예고 전후 gif: 한산, 가만히 선 순신(평타는 저절로) 둘레로 왜군 병사 셋이 걸어 들어와 친다.
## godot --path . --resolution 720x1280 -s res://tools/shots/walkup_gif.gd -- <출력 폴더> [초=12]
## 표시: h = 영웅이 맞음. 끝에 "WALKUP_GIF hurt=<맞은 수>" (영웅 체력은 채워 둔다).

const CROP := Vector2i(720, 960)
const SCALE := 0.5
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

var _hurt := 0
var _hurt_total := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var seconds := float(args[1]) if args.size() > 1 else 12.0
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	await _wait(6.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.hurt.connect(func(_amount: int) -> void:
		_hurt += 1
		_hurt_total += 1)
	if main.progress and main.progress.config:  # 강화 고르기 창이 끼지 않게
		var cfg := main.progress.config.duplicate() as RunConfig
		cfg.levels = null
		cfg.xp_base = 1000000000
		main.progress.config = cfg
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	for i in 3:
		var e := spawner.spawn_at(load(SOLDIER), spot + Vector2.UP.rotated(deg_to_rad(-50.0 + 50.0 * i)) * 300.0)
		e.target = player
		e.health.max = 999999  # 쓰러지지 않고 계속 들어온다
		e.health.current = 999999
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		player.health.current = player.health.max
		player.global_position = spot  # 가만히
		await RenderingServer.frame_post_draw
		shots.append(_grab())
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, "h" if _hurt > 0 else ""])
		_hurt = 0
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("WALKUP_GIF frames=%d hurt=%d draws=%d" % [shots.size(), _hurt_total, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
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
