extends SceneTree
## 내닫기 칸이 빌 때 튕긴 신호 (DashEmptyCue): 실제 main에서 적을 치우고 칸을 0으로 한 뒤 오른쪽으로 내닫기를 눌러
## 튕긴 순간부터 0.2초(60틀 고정)까지 영웅 둘레와 화면 아래 내닫기 칸을 잘라 이어 붙인다. capture.yml에 fixed_fps=60으로 돌린다.
## 출력: <out>/f_000.png… + times.txt (gif_dir) + strip.png (0, 3, 6, 9, 12틀) + 로그 줄.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/dash_empty_cue_gif.gd -- <out 폴더> [무대 id] [영웅 id]

const CROP := Vector2i(300, 300)
const PIPS := Vector2i(300, 96)
const FRAMES := 16


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1] if a.size() > 1 else "hansan_1592")
	GameSettings.hero_id = StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	seed(5)
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	sp.set_process(false)
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	for i in 90:  # 판이 자리 잡을 때까지 (적은 계속 치운다: 먼지·점만 보이게)
		for e in get_nodes_in_group(Enemy.GROUP):
			e.queue_free()
		await process_frame
	player.dash.charges = 0
	player.dash._progress = 0.0
	var hud: Hud = main.get(&"hud")
	var fired0 := player.dash.empty_gate.fired
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	for f in FRAMES:
		if f == 1:  # 0틀째 그림을 하나 찍은 뒤 튕김을 누른다
			player.dash._progress = 0.0
			player.request_dash(Vector2.RIGHT)
		await RenderingServer.frame_post_draw
		var full := root.get_texture().get_image()
		var at := Vector2i(player.get_global_transform_with_canvas().origin) - CROP / 2
		at = at.clamp(Vector2i.ZERO, full.get_size() - CROP)
		var pip_at := Vector2i(0, int(hud.size.y) - PIPS.y - 20) if hud else Vector2i(0, full.get_height() - PIPS.y - 20)
		var img := Image.create(CROP.x, CROP.y + PIPS.y, false, full.get_format())
		img.blit_rect(full, Rect2i(at, CROP), Vector2i.ZERO)
		img.blit_rect(full, Rect2i(pip_at, PIPS), Vector2i(0, CROP.y))
		shots.append(img)
		lines.append("%d 0" % int(f * 1000.0 / 60.0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	var keys := [0, 1, 4, 7, 10, 13]  # 누르기 전, 누른 틀, +3, +6, +9, +12틀
	var strip := Image.create(CROP.x * keys.size(), CROP.y + PIPS.y, false, shots[0].get_format())
	for k in keys.size():
		strip.blit_rect(shots[keys[k]], Rect2i(Vector2i.ZERO, shots[0].get_size()), Vector2i(k * CROP.x, 0))
	strip.save_png(out + "/strip.png")
	print("[dash-empty-cue] fired %d (before %d) charges %d dashing %s cue_node %s" % [player.dash.empty_gate.fired, fired0, player.dash.charges,
		str(player.is_dashing()), str(main.get_node_or_null("PlayerGroundFx/DashEmptyCue") != null or _has_cue(main))])
	quit()


func _has_cue(main: Node) -> bool:
	var g := main.get_node_or_null("PlayerGroundFx")
	if g == null:
		return false
	for c in g.get_children():
		if c is DashEmptyCue:
			return true
	return false
