extends SceneTree
## 시험판 '구매 잠금 켜기' (사용자 12-22): 세 곳(난이도·원정·2장 칸)에서 뜨는 구매 창과 사 본 뒤 화면. 폴드 7 바깥·안쪽 폭, 한·영.
## 판 하나 = 화면 넷을 가로로. godot --path . -s res://tools/shots/purchase_lock_shot.gd -- <출력 폴더>


func _initialize() -> void:
	_run()


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.full_unlocked = false
	GameSettings.test_open_all = false
	var stages: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597"]:
		if ResourceLoader.exists("res://data/stages/%s.tres" % id):
			stages.append(load("res://data/stages/%s.tres" % id))
	var yi: HeroData = load("res://data/heroes/sejong.tres")  # 순신은 세 칸이 무료라 2장 칸 창이 없다
	for sid in yi.campaign.ids():
		if not stages.any(func(s: StageTheme) -> bool: return s.id == sid) and ResourceLoader.exists("res://data/stages/%s.tres" % sid):
			stages.append(load("res://data/stages/%s.tres" % sid))
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		GameSettings.language = lang
		for sz: Array in [["cover", Vector2i(720, 1680)], ["inner", Vector2i(1153, 1280)]]:
			var shots: Array[Image] = []
			for what: String in ["difficulty", "expedition", "stage2", "bought"]:
				GameSettings.level_cleared = {}
				GameSettings.difficulty_id = &"normal"
				PurchaseLockTest.clear()
				PurchaseLockTest.toggle()
				var sv := SubViewport.new()
				sv.size = sz[1]
				sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				root.add_child(sv)
				var screen := StageSelect.new()
				screen.size = Vector2(sz[1])
				sv.add_child(screen)
				await process_frame
				var cleared := {}
				if what == "stage2" or what == "bought":
					var first: StringName = yi.campaign.ids()[0]
					DifficultyUnlock.mark(yi.id, 0, first)
					cleared = {"sejong": PackedStringArray([String(first)])}
				GameSettings.hero_cleared = cleared
				screen.open(yi, CampaignProgress.new(stages, cleared), all)
				screen.press({"difficulty": -4, "expedition": -2, "stage2": 1, "bought": 1}[what])
				for i in 3:
					await process_frame
				if what == "bought":
					screen.purchase_panel.service.buy()
					screen.purchase_panel.close()
					screen.queue_redraw()
				for i in 5:
					await process_frame
				await RenderingServer.frame_post_draw
				print("[lock-shot] %s %s %s panel=%s owned=%s real=%s" % [lang, sz[0], what, screen.purchase_panel.visible, FullUnlock.owned(), GameSettings.full_unlocked])
				shots.append(sv.get_texture().get_image())
				sv.queue_free()
			var w := shots[0].get_width()
			var board := Image.create(w * 4 + 36, shots[0].get_height(), false, shots[0].get_format())
			board.fill(Color.WHITE)
			for i in shots.size():
				board.blit_rect(shots[i], Rect2i(Vector2i.ZERO, shots[i].get_size()), Vector2i(i * (w + 12), 0))
			board.save_png(dir.path_join("lock_%s_%s.png" % [lang, sz[0]]))
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	quit()
