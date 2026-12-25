extends SceneTree
## 구매 안내 창 (사용자 12-22): 조건을 채운 때·못 채운 때·난이도 단추 위 글(한 번도 못 이김)을 S20(720x1600)·폴드 바깥(720x1680)·안쪽(1153x1280)에서, 한국어·영어.
## godot --path . -s res://tools/shots/purchase_ask_shot.gd -- <출력 폴더>


func _initialize() -> void:
	_run()


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.full_unlocked = false
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	var stages: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		stages.append(load("res://data/stages/%s.tres" % id))
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	for it: Array in [["s20", Vector2i(720, 1600), "ko"], ["s20", Vector2i(720, 1600), "en"], ["cover", Vector2i(720, 1680), "ko"],
			["fold", Vector2i(1153, 1280), "ko"], ["fold", Vector2i(1153, 1280), "en"]]:
		Loc.apply(it[2])
		var sz := [it[0] + "_" + it[2], it[1]]
		for ready in [true, false]:
			var sv := SubViewport.new()
			sv.size = sz[1]
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(sv)
			var screen := StageSelect.new()
			screen.size = Vector2(sz[1])
			sv.add_child(screen)
			await process_frame
			GameSettings.level_cleared = {}
			var cleared := {}
			if ready:
				var ids := PackedStringArray()
				for sid in yi.campaign.ids():
					ids.append(String(sid))
					DifficultyUnlock.mark(yi.id, 0, sid)
				cleared = {"yi_sun_sin": ids}
			screen.open(yi, CampaignProgress.new(stages, cleared), all)
			screen.press(-4 if ready else -2)  # 못 채운 때는 원정 (조건 두 줄)
			for i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			sv.get_texture().get_image().save_png(dir.path_join("ask_%s_%s.png" % [sz[0], "ready" if ready else "wait"]))
			if not ready:  # 창을 닫은 목록: 난이도 단추 위 글
				screen.purchase_panel.close()
				screen.press(-4)
				for i in 4:
					await process_frame
				await RenderingServer.frame_post_draw
				sv.get_texture().get_image().save_png(dir.path_join("list_%s.png" % sz[0]))
			sv.queue_free()
	Loc.apply(Loc.KO)
	await _notices(dir)
	GameSettings.remove_save_files()
	quit()


## 구매 복원·사기 결과 글 (12-24): 창 맨 아래 줄. 글마다 한 장, 가장 긴 글은 영어로도.
func _notices(dir: String) -> void:
	for it: Array in [["finding", "", "ko"], ["none", PurchaseService.NOT_FOUND, "ko"], ["cannot", PlayPurchaseBackend.fail_text(5, ""), "ko"],
			["cannot", PlayPurchaseBackend.fail_text(5, ""), "en"]]:
		Loc.apply(it[2])
		var sv := SubViewport.new()
		sv.size = Vector2i(720, 1280)
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sv)
		var panel := PurchasePanel.new()
		panel.size = Vector2(720, 1280)
		sv.add_child(panel)
		panel.service = PurchaseService.new()
		panel.service.price_text = "₩4,900"
		panel.service.status = PurchaseService.Status.READY
		await process_frame
		panel.open("어려움은 전체판에서 열립니다")
		panel.service.restoring = it[1] == ""
		panel.service.notice = it[1]
		panel.queue_redraw()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(dir.path_join("notice_%s_%s.png" % [it[0], it[2]]))
		panel.service.free()
		sv.queue_free()
	Loc.apply(Loc.KO)
