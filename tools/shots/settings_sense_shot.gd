extends SceneTree
## 설정 화면 사진 (감도 다섯 단추, 12-25): S20(1080×2400 → 720×1600), 폴드 7 안쪽(1968×2184 → 1154×1280), 바깥(1080×2520 → 720×1680), 영어.
## godot --path . -s res://tools/shots/settings_sense_shot.gd -- <출력 폴더>


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	GameSettings.settings_path = GameSettings.test_path()
	await _shot(out.path_join("settings_s20.png"), Vector2i(1080, 2400), Vector2i(720, 1600), 1, 4, false)
	await _shot(out.path_join("settings_fold_inner.png"), Vector2i(1968, 2184), Vector2i(1154, 1280), 4, 2, false)
	await _shot(out.path_join("settings_fold_cover.png"), Vector2i(1080, 2520), Vector2i(720, 1680), 0, 3, false)
	await _shot(out.path_join("settings_en.png"), Vector2i(720, 1280), Vector2i(720, 1280), 4, 0, true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.settings_path))
	print("settings shots saved to ", out)
	quit()


func _shot(path: String, px: Vector2i, view: Vector2i, dash: int, charge: int, english: bool) -> void:
	GameSettings.dash_sense = dash
	GameSettings.charge_start = charge
	Loc.apply(Loc.EN if english else Loc.KO)
	var sv := SubViewport.new()
	sv.size = px
	sv.size_2d_override = view
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var bg := ColorRect.new()  # 판 화면 대신 어두운 바탕
	bg.color = Color(0.1, 0.12, 0.16)
	bg.size = Vector2(view)
	sv.add_child(bg)
	var s := SettingsScreen.new()
	s.size = Vector2(view)
	sv.add_child(s)
	await process_frame
	s.open()
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)
	s.close()
	sv.queue_free()
	await process_frame
