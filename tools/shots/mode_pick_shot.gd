extends SceneTree
## 곁 모드 단추 촬영 (사용자 12-24 "너무 칸이 작다" · "굳이 선택을 두 번…"): 전장 고르기의 큰 단추 둘 (첫 판 설명 / 기록 줄 / 맛보기 줄)을
## 세 화면 (보통 720x1280 · 폴드 바깥 720x1680 · 폴드 안쪽 1152x1280)과 영어로.
## godot --path . --rendering-driver opengl3 -s res://tools/shots/mode_pick_shot.gd -- <출력 폴더>

const VIEWS := {"phone": Vector2i(720, 1280), "cover": Vector2i(720, 1680), "inner": Vector2i(1152, 1280)}

var sv: SubViewport


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "user://"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.run_records = {}
	GameSettings.hero_clears = {}
	GameSettings.hero_cleared = {}
	SideMode.data(SideMode.HUNT).ready = true
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	var real: Array[StageTheme] = []
	for id in yi.campaign.ids():
		if ResourceLoader.exists("res://data/stages/%s.tres" % id):
			real.append(load("res://data/stages/%s.tres" % id))
	for name: String in VIEWS:
		for en: bool in [false, true]:
			Loc.english = en
			GameSettings.run_records = {}
			sv = SubViewport.new()
			sv.size = VIEWS[name]
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(sv)
			var sel := StageSelect.new()
			sel.size = Vector2(VIEWS[name])
			sv.add_child(sel)
			await process_frame
			sel.open(yi, CampaignProgress.new(real, {}), all)
			var tag := name + ("_en" if en else "")
			await _shot(dir.path_join("pick_%s_1_list.png" % tag))
			RunRecords.recording = true
			SideRecords.submit(SideMode.data(SideMode.ENDLESS), yi.id, {"t": 754.0, "k": 931, "r": 5})
			SideRecords.submit(SideMode.data(SideMode.HUNT), yi.id, {"n": 9, "t": 512.0, "difficulty": DifficultyList.get_default().level_of(GameSettings.difficulty_id)})
			sel.queue_redraw()
			await _shot(dir.path_join("pick_%s_2_record.png" % tag))
			if name == "phone":  # 전체판 없이: 적장 사냥은 맛보기 줄
				GameSettings.run_records = {}
				var rules := FullUnlockRules.new()
				rules.enabled = true
				FullUnlock.rules_override = rules
				GameSettings.full_unlocked = false
				sel.queue_redraw()
				await _shot(dir.path_join("pick_%s_3_free.png" % tag))
				FullUnlock.rules_override = null
			print("[pick-shot] %s vp %s row %s" % [tag, sel.size, StageSelectSide.rect(sel.size)])
			sv.queue_free()
			await process_frame
	Loc.english = false
	GameSettings.run_records = {}
	quit()


func _shot(path: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)
