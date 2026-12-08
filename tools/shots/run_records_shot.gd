extends SceneTree
## 깬 시간 기록 (사용자 12-08) 촬영: (가) 이긴 판 결과 화면 — 기록 띠 + 이니셜 새기기 (새기기 전, 새긴 뒤),
## (나) 전장 고르기 — 패의 가장 빠름·첫 도전·안 맞음 표시·두루마리 표시, (다) 으뜸 다섯 두루마리 펼침. 그리기 호출은 draws.txt.
## godot --path . --rendering-driver opengl3 -s res://tools/shots/run_records_shot.gd -- <출력 폴더>

var sv: SubViewport
var _lines: PackedStringArray = []


func _initialize() -> void:
	_run()


func _shot(path: String, tag: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	_lines.append("%s draw_calls=%d primitives=%d" % [tag,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	sv.get_texture().get_image().save_png(path)


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.run_records = {}
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var ids := yi.campaign.ids()
	var s0: StringName = ids[0]
	for e in [["KSH", 251.0, "sejong", 2], ["JMY", 233.0, "gwanggaeto", 0], ["SIM", 219.0, "shin_saimdang", 1], ["LEE", 305.0, "shin_saimdang", 3]]:
		RunRecords.submit(StringName(e[2]), s0, 0, e[1], 0, e[3])
		RunRecords.carve(s0, 0, RunRecords.board(s0, 0).map(func(x: Dictionary) -> float: return x["t"]).find(e[1]), e[0])
	for i in 30:
		await process_frame
	# (가) 결과 화면
	var hud := Hud.new()
	hud.size = Vector2(720, 1280)
	sv.add_child(hud)
	var st := GameState.new()
	st.result = GameState.Result.VICTORY
	st.boss_killed = true
	st.elapsed = 224.0
	st.kills = 187
	hud.state = st
	hud.stage = load("res://data/stages/%s.tres" % s0)
	await _shot(dir.path_join("result_plain.png"), "result_plain (전: 기록 띠 없음)")
	var r := RunRecords.submit(&"yi_sun_sin", s0, 0, 224.0, 0, 0)
	r["stage"] = s0
	r["level"] = 0
	hud.run_record = r
	var carve := InitialsCarve.make(hud, r)
	hud.add_child(carve)
	await _shot(dir.path_join("result_before_carve.png"), "result_with_record")
	carve.letters = PackedInt32Array([7, 7, 18])  # HHS
	carve.selected = 2
	carve.carve()
	for i in 40:
		await process_frame
	await _shot(dir.path_join("result_carved.png"), "result_carved")
	hud.free()
	# (나) 전장 고르기 + (다) 두루마리
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray([String(s0)])}
	GameSettings.difficulty_id = &"normal"
	var stages: Array[StageTheme] = []
	for sid in ids:
		var path := "res://data/stages/%s.tres" % sid
		stages.append(load(path) if ResourceLoader.exists(path) else StageTheme.new())
		stages[-1].id = sid
	var sel := StageSelect.new()
	sel.size = Vector2(720, 1280)
	sv.add_child(sel)
	var all: Array[HeroData] = [yi]
	var kept: Dictionary = GameSettings.run_records.duplicate(true)
	GameSettings.run_records = {}
	sel.open(yi, CampaignProgress.new(stages, GameSettings.hero_cleared), all)
	await _shot(dir.path_join("stage_select_plain.png"), "stage_select_plain (전: 기록 없음)")
	GameSettings.run_records = kept
	sel.open(yi, CampaignProgress.new(stages, GameSettings.hero_cleared), all)
	await _shot(dir.path_join("stage_select_records.png"), "stage_select_records")
	sel.press(-100)
	for i in 30:
		await process_frame
	await _shot(dir.path_join("stage_select_scroll.png"), "stage_select_scroll")
	FileAccess.open(dir.path_join("draws.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")
	quit()
