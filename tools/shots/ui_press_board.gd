extends SceneTree
## 빨강 없앤 메뉴 눌림·고름 판 (12-16): 720×1280 화면 여덟 장을 360×640으로 줄여 4×2 판 하나로.
## 설정(켬·밀대), 나가기 확인, 언어 고르기, 영웅 카드 누름, 전장 카드 누름, 원정 누름, 난이도 누름, 단추 견본(누름·켬·큰 칸 누름).
## godot --path . --resolution 720x1280 -s res://tools/shots/ui_press_board.gd -- <출력 폴더>

const W := 720
const H := 1280
var sv: SubViewport


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.full_unlocked = true
	sv = SubViewport.new()
	sv.size = Vector2i(W, H)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	for i in 20:
		await process_frame
	var shots: Array[Image] = []
	shots.append(await _settings(false))
	shots.append(await _settings(true))
	shots.append(await _language())
	shots.append(await _hero())
	for what in [0, -2, -4]:
		shots.append(await _stage(what))
	shots.append(await _swatch())
	var board := Image.create(360 * 4, 640 * 2, false, Image.FORMAT_RGBA8)
	for k in shots.size():
		var img := shots[k]
		img.save_png(out.path_join("ui_%d.png" % k))
		img.resize(360, 640, Image.INTERPOLATE_LANCZOS)
		board.blit_rect(img, Rect2i(0, 0, 360, 640), Vector2i(360 * (k % 4), 640 * (k / 4)))
	board.save_png(out.path_join("ui_press_board.png"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.settings_path))
	print("ui board saved to ", out)
	quit()


func _grab(node: Node) -> Image:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	node.queue_free()
	await process_frame
	return img


func _bg() -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.16)
	bg.size = Vector2(W, H)
	sv.add_child(bg)
	return bg


func _settings(confirm: bool) -> Image:
	var bg := _bg()
	var s := SettingsScreen.new()
	s.size = Vector2(W, H)
	bg.add_child(s)
	await process_frame
	s.open()
	if confirm:
		s.handle_touch(0, s.exit_rect().get_center(), true)
		s.handle_touch(0, s.exit_rect().get_center(), false)
	return await _grab(bg)


func _language() -> Image:
	var p := LanguagePick.new()
	p.size = Vector2(W, H)
	sv.add_child(p)
	await process_frame
	p.open(Loc.KO)
	return await _grab(p)


func _hero() -> Image:
	var list: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]:
		list.append(load("res://data/heroes/%s.tres" % id) as HeroData)
	var hs := HeroSelect.new()
	hs.size = Vector2(W, H)
	sv.add_child(hs)
	await process_frame
	hs.open(list)
	hs.handle_touch(1000, hs.slot_rect(0).get_center(), true)  # 누른 채 (떼지 않음)
	return await _grab(hs)


## what: 0 = 첫 전장 카드, -2 = 원정, -4 = 난이도 (누른 채).
func _stage(what: int) -> Image:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var others: Array[HeroData] = [yi, load("res://data/heroes/gwanggaeto.tres")]
	var stages: Array[StageTheme] = []
	for sid in yi.campaign.ids():
		var path := "res://data/stages/%s.tres" % sid
		stages.append(load(path) if ResourceLoader.exists(path) else StageTheme.new())
		stages[-1].id = sid
	var screen := StageSelect.new()
	screen.size = Vector2(W, H)
	sv.add_child(screen)
	await process_frame
	screen.open(yi, CampaignProgress.new(stages, {}), others)
	var at: Vector2
	match what:
		0: at = screen.card_rect(0).get_center()
		-2: at = screen.expedition_rect().get_center()
		_: at = DifficultyPick.rect(Vector2(W, H)).get_center()
	screen.handle_touch(1000, at, true)
	return await _grab(screen)


## 단추 견본: 보통·누름 단추, 켬·끔 칸, 큰 칸 보통·누름 (이니셜 새김 칸이 쓰는 모양).
func _swatch() -> Image:
	var bg := _bg()
	var c := Control.new()
	c.size = Vector2(W, H)
	c.draw.connect(func() -> void:
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(0, 120), "견본", 60, UiStyle.GOLD, W)
		UiStyle.button(c, Rect2(60, 200, 280, 90), "단추", 40, false)
		UiStyle.button(c, Rect2(380, 200, 280, 90), "누름", 40, true)
		UiStyle.state_panel(c, Rect2(60, 360, 280, 70), false)
		UiStyle.state_text(c, Vector2(60, 410), "끔", 32, false, Color(UiStyle.PAPER, 0.6), 280)
		UiStyle.state_panel(c, Rect2(380, 360, 280, 70), true)
		UiStyle.state_text(c, Vector2(380, 410), "켬", 32, true, Color(UiStyle.PAPER, 0.6), 280)
		UiStyle.press_panel(c, Rect2(60, 500, 280, 300), false, UiStyle.GOLD)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(60, 680), "가", 120, UiStyle.PAPER, 280)
		UiStyle.press_panel(c, Rect2(380, 500, 280, 300), true, UiStyle.GOLD)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(380, 680), "가", 120, UiStyle.PAPER, 280))
	bg.add_child(c)
	return await _grab(bg)
