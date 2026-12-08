extends SceneTree
## 난이도 한눈에 (사용자 12-08) 전후 촬영: 같은 저장(순신 1장 보통·어려움 이김, 2장 보통 이김)으로 전장 고르기를
## 보통·어려움·지옥 세 번 찍고(row.png: 360x640 셋 나란히), 판 중 왼쪽 위(hud.png: 셋 나란히)를 찍는다. 그리기 호출은 draws.txt.
## 예전 코드(DifficultyLook 없음)에서도 돈다 — 그때 판 중 인장 칸은 비어 있다.
## godot --path . --rendering-driver opengl3 -s res://tools/shots/difficulty_look_shot.gd -- <출력 폴더>

const LEVELS := [&"normal", &"hard", &"hell"]

var sv: SubViewport
var _lines: PackedStringArray = []


func _initialize() -> void:
	_run()


func _settle() -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _draws(tag: String) -> void:
	await _settle()
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_lines.append("%s draw_calls=%d primitives=%d" % [tag, calls, prims])


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	GameSettings.settings_path = GameSettings.test_path()
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var ids := yi.campaign.ids()
	var stages: Array[StageTheme] = []
	for sid in ids:
		var path := "res://data/stages/%s.tres" % sid
		stages.append(load(path) if ResourceLoader.exists(path) else StageTheme.new())
		stages[-1].id = sid
	var cleared := {"yi_sun_sin": PackedStringArray([String(ids[0]), String(ids[1])])}
	GameSettings.hero_cleared = cleared
	GameSettings.level_cleared = {}
	GameSettings.full_unlocked = true
	DifficultyUnlock.mark(&"yi_sun_sin", 0, ids[0])
	DifficultyUnlock.mark(&"yi_sun_sin", 0, ids[1])
	DifficultyUnlock.mark(&"yi_sun_sin", 1, ids[0])
	var row := Image.create(1080, 640, false, Image.FORMAT_RGBA8)
	for i in 30:  # 첫 그림 전 셰이더·글꼴 준비 (첫 칸이 비던 것)
		await process_frame
	for k in LEVELS.size():
		GameSettings.difficulty_id = LEVELS[k]
		var screen := StageSelect.new()
		screen.size = Vector2(720, 1280)
		sv.add_child(screen)
		var all: Array[HeroData] = [yi]
		screen.open(yi, CampaignProgress.new(stages, cleared), all)
		await _draws("stage_select_%s" % LEVELS[k])
		var img := sv.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_LANCZOS)
		row.blit_rect(img, Rect2i(0, 0, 360, 640), Vector2i(360 * k, 0))
		screen.free()
	row.save_png(dir.path_join("row.png"))
	await _hud(dir, ids)
	FileAccess.open(dir.path_join("draws.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")
	quit()


## 판 중 왼쪽 위 (영웅 묶음 + 난이도 인장): 실제 판을 띄워 위 왼쪽 360x200을 자른다. 인장만의 그리기 호출은 빈 화면 대비로.
func _hud(dir: String, ids: Array) -> void:
	var strip := Image.create(1080, 200, false, Image.FORMAT_RGBA8)
	var look: GDScript = load("res://scripts/ui/difficulty_look.gd") if ResourceLoader.exists("res://scripts/ui/difficulty_look.gd") else null
	for k in LEVELS.size():
		GameSettings.title_seen = true
		GameSettings.opening_seen = true
		GameSettings.hero_picked = true
		GameSettings.want_stage_list = false
		GameSettings.hero_id = &"yi_sun_sin"
		GameSettings.stage_id = ids[0]  # 1장 (어려움으로 이겨 지옥이 열린 칸)
		GameSettings.tutorial_done = true
		GameSettings.tutorial_enabled = false
		GameSettings.coach_seen = true
		GameSettings.difficulty_id = LEVELS[k]
		GameSettings.test_open_all = true  # 판 중 인장: 어느 전장이든 고른 단계 그대로
		GameSettings.save_settings()
		var main: Node = load("res://scenes/main.tscn").instantiate()
		sv.add_child(main)
		for i in 150:  # 무대 문구가 지나가게
			await physics_frame
		await _settle()
		var img := sv.get_texture().get_image()
		strip.blit_rect(img, Rect2i(0, 0, 360, 200), Vector2i(360 * k, 0))
		main.free()
		await process_frame
	strip.save_png(dir.path_join("hud.png"))
	# 인장 하나의 그리기 호출: 빈 Control 대비
	var c := Control.new()
	c.size = Vector2(720, 1280)
	sv.add_child(c)
	await _draws("empty")
	if look:
		c.draw.connect(func() -> void: look.call(&"hud_seal", c, 2))
		c.queue_redraw()
		await _draws("hud_seal_hell")
	c.free()
