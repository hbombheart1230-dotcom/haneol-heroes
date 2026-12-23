extends SceneTree
## 전장 고르기에서 고른 난이도가 닫힌 패가 낮춰 뛴다고 보이는지 + 시험 열림 한 줄 (12-23 메인). 앞 SHA(새 클래스 없음)에서도 돌도록 새 클래스는 ResourceLoader로 부른다.
## godot --path . -s res://tools/shots/difficulty_lowered_shot.gd -- <출력 폴더> [fold]
## 순신: 첫 칸만 보통으로 깸, 난이도 단추는 어려움. 그림: stage_hard_chosen(구매 잠금 끔), stage_release_like(출시판처럼 안 삼: 위 표시 글), test_settings(시험 화면).


func _initialize() -> void:
	_run()


func _shot(sv: SubViewport, path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	DirAccess.make_dir_recursive_absolute(dir)
	var fold: bool = OS.get_cmdline_user_args().has("fold")
	HitRecordLog.force = true
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.test_open_all = false
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var stages: Array[StageTheme] = []
	for id in ["hansan_1592", "myeongnyang_1597", "noryang_1598"]:
		stages.append(load("res://data/stages/%s.tres" % id))
	var first: StringName = yi.campaign.ids()[0]
	DifficultyUnlock.mark(yi.id, 0, first)
	var cleared := {"yi_sun_sin": PackedStringArray([String(first)])}
	var all: Array[HeroData] = [yi]
	GameSettings.difficulty_id = &"hard"
	var sv := SubViewport.new()
	sv.size = Vector2i(1153, 1280) if fold else Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var screen := StageSelect.new()
	screen.size = Vector2(sv.size)
	sv.add_child(screen)
	await process_frame
	screen.open(yi, CampaignProgress.new(stages, cleared), all)
	await _shot(sv, dir.path_join("stage_hard_chosen.png"))
	var mode := "res://scripts/store/release_look_mode.gd"
	if ResourceLoader.exists(mode):
		var m: GDScript = load(mode)
		m.call("set_mode", 1)  # 출시판처럼 (안 삼)
		screen.queue_redraw()
		await _shot(sv, dir.path_join("stage_release_like.png"))
	screen.visible = false
	var ts := TestSettingsScreen.new()
	ts.size = Vector2(sv.size)
	sv.add_child(ts)
	await process_frame
	ts.open()
	await _shot(sv, dir.path_join("test_settings.png"))
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	quit()
