extends SceneTree
## 막기 그림 전후 나란히 (사용자 12-23): 왼쪽 = 예전 발밑 먹 고리 (아래 OldRing이 옛 그림을 그대로), 오른쪽 = 붓 방패 수 + 붓 획.
## 막기 셋을 두고 졸병이 양옆에서 실제로 친다 → 4.6초 숨 고르기(다시 참) → 또 친다. 영웅은 치지 않음.
## godot --path . --resolution 720x1280 --fixed-fps 30 -s res://tools/shots/guard_mark_clip.gd -- <out> [영웅 = yi_sun_sin] [무대 = hansan_1592] [초 = 7]
## 줄 [cost] (그리기 호출 전후) · [guard] 막은 때.

const FPS := 30
const CROP := Rect2i(0, 0, 720, 900)  # 위 띠부터 영웅까지
const W := 480
const H := 600

var _left: Array[Image] = []


class OldRing extends Node2D:
	var g: PlayerGuard
	var t := 0.0
	var brk := -1.0
	var was := 0

	func _process(delta: float) -> void:
		t += delta
		var n := g.remaining()
		if n < was:
			brk = 0.0
		was = n
		if brk >= 0.0:
			brk += delta
			if brk > 0.35:
				brk = -1.0
		queue_redraw()

	func _draw() -> void:
		var r := g.player.body_radius * 1.25
		var foot := Vector2(0, g.player.body_radius * 0.5)
		for i in g.remaining():
			var rr := r + i * 9.0 + sin(t * 3.0 + i) * 1.5
			InkPaint.ring(self, foot, rr + 5.5, Color(0.85, 0.8, 0.6, 0.55))
			InkPaint.ring(self, foot, rr + 2.5, Color(0.1, 0.09, 0.11, 0.75))
		if brk >= 0.0:
			var k := brk / 0.35
			InkPaint.ring(self, foot, (r + g.remaining() * 9.0) * (1.0 + 0.8 * k), Color(0.1, 0.09, 0.11, 0.75 * (1.0 - k)))


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] + "/clip"
	var hero := StringName(a[1]) if a.size() > 1 else &"yi_sun_sin"
	var stage := StringName(a[2]) if a.size() > 2 else &"hansan_1592"
	var n := roundi((float(a[3]) if a.size() > 3 else 7.0) * FPS)
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var d := GuardStrokeData.get_default()
	var keep := [d.icon, d.ink, d.edge, d.word]
	d.icon = null
	d.ink.a = 0.0
	d.edge.a = 0.0
	d.word = ""
	await _pass(false, hero, stage, n, "")
	d.icon = keep[0]
	d.ink = keep[1]
	d.edge = keep[2]
	d.word = keep[3]
	await _pass(true, hero, stage, n, out)
	var t := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	for f in n:
		t.store_line("%d" % roundi(f * 1000.0 / FPS))
	t.close()
	quit()


func _pass(on: bool, hero: StringName, stage: StringName, n: int, out: String) -> void:
	seed(7)
	VfxRng.seed_for_test(7)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	p.get_node("AutoAttack").process_mode = Node.PROCESS_MODE_DISABLED
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	p.hero = p.hero.duplicate() as HeroData
	p.hero.guard_charges = 3
	var g := PlayerGuard.attach(p)
	g.refill()
	if not on:
		var old := OldRing.new()
		old.g = g
		old.was = 3
		p.add_child(old)
		p.move_child(old, 0)
	var tag := Label.new()
	tag.text = "바꾼 뒤" if on else "지금"
	tag.add_theme_font_override("font", UiStyle.TITLE_FONT)
	tag.add_theme_font_size_override("font_size", 54)
	tag.add_theme_constant_override("outline_size", 12)
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.position = Vector2(280, 740)
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.add_child(tag)
	main.add_child(layer)
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	var grunt: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for off: Vector2 in [Vector2(150, -10), Vector2(-260, 40)]:
		var e := sp.spawn_at(grunt, p.global_position + off)
		e.health.max = 99999
		e.health.current = 99999
	var draws := 0.0
	var was := 3
	for f in n:
		if f == roundi(4.6 * FPS):
			g.refill()
		p.health.current = p.health.max
		await RenderingServer.frame_post_draw
		if g.remaining() < was:
			print("[guard] new %s frame %d left %d side %s" % [on, f, g.remaining(), PlayerGuard.hit_side(p)])
		was = g.remaining()
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var img := root.get_texture().get_image()
		img = img.get_region(Rect2i(CROP.position * img.get_width() / 720, CROP.size * img.get_width() / 720))
		img.resize(W, H, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGB8)
		if out == "":
			_left.append(img)
			continue
		var both := Image.create(W * 2 + 8, H, false, Image.FORMAT_RGB8)
		both.fill(Color.BLACK)
		both.blit_rect(_left[f], Rect2i(0, 0, W, H), Vector2i.ZERO)
		both.blit_rect(img, Rect2i(0, 0, W, H), Vector2i(W + 8, 0))
		both.save_png("%s/f_%03d.png" % [out, f])
	print("[cost] new %s draws mean %.1f" % [on, draws / n])
	main.queue_free()
	for i in 10:
		await process_frame
