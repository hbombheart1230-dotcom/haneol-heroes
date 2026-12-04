extends SceneTree
## 전장 고르기의 난이도 단추가 여는 차례대로 어떻게 보이나 (순신, 실제 무대 4개):
## (가) 새 저장 — 보통만, 단추 위 "어려움 · 보통을 다 깨면 열림", (나) 한산을 보통으로 이김 — 어려움 고름, "지옥 · …" 줄,
## (다) 한산을 어려움으로 이김 — 지옥 고름, 안내 줄 없음.
## godot --path . -s res://tools/shots/difficulty_unlock_shot.gd -- <출력 폴더>


func _initialize() -> void:
	_run()


var sv: SubViewport


func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	GameSettings.settings_path = GameSettings.test_path()  # 단추가 저장해도 실제 설정은 그대로
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var screen := StageSelect.new()
	screen.size = Vector2(720, 1280)
	sv.add_child(screen)
	await process_frame
	var real: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		real.append(load("res://data/stages/%s.tres" % id))
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	GameSettings.hero_clears = {}
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	GameSettings.difficulty_id = &"normal"
	screen.open(yi, CampaignProgress.new(real, GameSettings.hero_cleared), all)
	await _shot(dir.path_join("difficulty_a_normal_only.png"))
	RunEnd.apply(yi, &"hansan_1592", 8, true, 200.0, 0)  # 보통으로 이김 (판 끝 기록)
	screen.open(yi, CampaignProgress.new(real, GameSettings.hero_cleared), all)
	screen.press(-4)  # 단추: 보통 → 어려움
	await _shot(dir.path_join("difficulty_b_hard_open.png"))
	RunEnd.apply(yi, &"hansan_1592", 10, true, 240.0, 1)  # 어려움으로 이김
	screen.open(yi, CampaignProgress.new(real, GameSettings.hero_cleared), all)
	screen.press(-4)  # 어려움 → 지옥
	await _shot(dir.path_join("difficulty_c_hell_open.png"))
	print("difficulty_unlock_shot: ", GameSettings.difficulty_id, " ", GameSettings.level_cleared)
	DirAccess.remove_absolute(GameSettings.settings_path)
	quit()
