extends SceneTree
## 화면 안내(CoachScreen)와 그 뒤 조작 연습 화면을 화면 크기별로 찍어 한 장에 모은다 (이순신, 한산, 기술 단추 켬 기본).
## godot --path . --resolution 720x1280 -s res://tools/shots/coach_shot.gd -- <출력.png> [nobutton|cards]
## cards: 대신 연습의 패 고르기 화면 한 줄.
## 윗줄 = 화면 안내, 아랫줄 = 닫은 뒤 연습. 칸 = 16:9, Fold 7 겉 화면, Fold 7 안 화면 (절반 크기).
## 설정은 따로 된 파일에 써서 실제 설정을 건드리지 않는다.

const SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(720, 1680), Vector2i(1153, 1280)]
const GAP := 8

var cards := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var button := not (a.size() > 1 and a[1] == "nobutton")
	cards = a.size() > 1 and a[1] == "cards"
	var width := -GAP
	var tall := 0
	for s in SIZES:
		width += s.x / 2 + GAP
		tall = maxi(tall, s.y / 2)
	var sheet := Image.create(width, tall if cards else tall * 2 + GAP, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.WHITE)
	var x := 0
	for s in SIZES:
		var shots := await _shots(s, button)
		for row in shots.size():
			var img: Image = shots[row]
			img.resize(s.x / 2, s.y / 2, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, row * (tall + GAP)))
		x += s.x / 2 + GAP
	sheet.save_png(a[0])
	quit()


## 한 크기에서 [안내 화면, 연습 화면].
func _shots(size: Vector2i, button: bool) -> Array:
	GameSettings.settings_path = "user://coach_shot_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.hero_stages = {}
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = false
	GameSettings.skill_button_enabled = button
	GameSettings.save_settings()
	paused = false
	var sv := SubViewport.new()
	sv.size = size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	var out := []
	for i in 30:
		await process_frame
	if cards:
		main.coach_screen.close()
		var run: TutorialProgress = main.tutorial_director.run
		while not run.is_done() and run.current().event != &"upgrade":
			run.pass_step()
		for i in 600:
			if main.seal_choice.is_open():
				break
			await process_frame
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		print("[coach_shot] %s cards=%s" % [size, main.seal_choice.is_open()])
		out.append(sv.get_texture().get_image())
		main.seal_choice.pick(0)
		paused = false
		sv.queue_free()
		for i in 3:
			await process_frame
		return out
	await RenderingServer.frame_post_draw
	out.append(sv.get_texture().get_image())
	print("[coach_shot] %s open=%s" % [size, main.coach_screen.is_open()])
	main.coach_screen.close()
	for i in 45:
		await process_frame
	await RenderingServer.frame_post_draw
	out.append(sv.get_texture().get_image())
	main.tutorial_director.run.skip()
	paused = false
	sv.queue_free()
	for i in 3:
		await process_frame
	return out
