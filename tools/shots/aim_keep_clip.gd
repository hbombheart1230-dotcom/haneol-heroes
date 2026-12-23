extends SceneTree
## 겨눈 적 붙잡기 전후 나란히 (AimKeep, 사용자 12-23): 왼쪽 = 끔(예전), 오른쪽 = 켬. 같은 자리·같은 손.
## 0~4초 대장을 치는데 졸병이 사이를 가로지름 → 4~6초 물러나며 침 (뒤에 졸병) → 6.4초 화면이 빔, 계속 탭 → 9.4초 적이 다시 나옴.
## godot --path . --resolution 720x1280 --fixed-fps 30 -s res://tools/shots/aim_keep_clip.gd -- <out> [영웅 = sejong] [무대 = gyeongbokgung_1433] [초 = 11]
## 결과: <out>/clip/f_000.png + times.txt, 줄 [cost] (그리기 호출 전후).

const FPS := 30
const CROP := Rect2i(0, 130, 720, 900)  # 싸움 자리만 크게
const W := 480
const H := 600

var _left: Array[Image] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] + "/clip"
	var hero := StringName(a[1]) if a.size() > 1 else &"sejong"
	var stage := StringName(a[2]) if a.size() > 2 else &"gyeongbokgung_1433"
	var n := roundi((float(a[3]) if a.size() > 3 else 11.0) * FPS)
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_seen = PackedStringArray(["walk_filled"])  # 처음 한 번 안내가 왼쪽만 가리지 않게
	await _pass(false, hero, stage, n, "")
	await _pass(true, hero, stage, n, out)
	var t := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	for f in n:
		t.store_line("%d" % roundi(f * 1000.0 / FPS))
	t.close()
	quit()


func _enemy(sp: EnemySpawner, d: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(d, at)
	e.speed_mult = 0.0
	if e.attack:
		e.attack.hold(9999.0)
	e.health.max = 999999
	e.health.current = 999999
	return e


func _pass(on: bool, hero: StringName, stage: StringName, n: int, out: String) -> void:
	seed(7)
	VfxRng.seed_for_test(7)
	AimKeepData.get_default().on = on
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	var c := p.get_node("SkillCaster") as SkillCaster
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	p.grant_invulnerability(9999.0)
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	var tag := Label.new()
	tag.text = "바꾼 뒤" if on else "지금"
	tag.add_theme_font_override("font", UiStyle.TITLE_FONT)
	tag.add_theme_font_size_override("font_size", 54)
	tag.add_theme_constant_override("outline_size", 12)
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.position = Vector2(280, 880)
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.add_child(tag)
	main.add_child(layer)
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	var grunt: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var o := p.global_position
	var boss := _enemy(sp, sp.boss_data, o + Vector2(0, -330))
	var walker: Enemy = null
	p.facing = Vector2.UP
	var draws := 0.0
	var tap_in := 0
	var switches := 0
	var last: Node2D = null
	for f in n:
		var t := float(f) / FPS
		if f == FPS:
			walker = _enemy(sp, grunt, o + Vector2(300, -150))
		if walker and is_instance_valid(walker):
			walker.global_position = o + Vector2(300.0 - (t - 1.0) * 150.0, -150) if t < 4.0 else o + Vector2(20, 230)
		p.set_move_input(Vector2.DOWN * 0.5 if t > 4.1 and t < 5.6 else Vector2.ZERO)
		if f == roundi(6.4 * FPS):
			for x in sp.get_children():
				if x is Enemy:
					x.queue_free()
			walker = null
		if f == roundi(9.4 * FPS):
			_enemy(sp, grunt, p.global_position + Vector2(0, -260))
		tap_in -= 1
		if tap_in <= 0 and t > 0.4:
			c.combo_tap()
			tap_in = 8
		var aim := RangedAim.target(c.auto_attack(), c.auto_attack().enemies())
		if aim and last and is_instance_valid(last) and aim != last:
			switches += 1
		last = aim
		await RenderingServer.frame_post_draw
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var img := root.get_texture().get_image()
		img = img.get_region(Rect2i(CROP.position * img.get_width() / 720, CROP.size * img.get_width() / 720))
		img.resize(W, H, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGB8)
		if out == "":
			_left.append(img)
		else:
			var both := Image.create(W * 2 + 8, H, false, Image.FORMAT_RGB8)
			both.fill(Color.BLACK)
			both.blit_rect(_left[f], Rect2i(0, 0, W, H), Vector2i.ZERO)
			both.blit_rect(img, Rect2i(0, 0, W, H), Vector2i(W + 8, 0))
			both.save_png("%s/f_%03d.png" % [out, f])
	print("[cost] keep %s draws mean %.1f switches %d" % [on, draws / n, switches])
	if is_instance_valid(boss):
		boss.queue_free()
	main.queue_free()
	for i in 10:
		await process_frame
