extends SceneTree
## 칭호 촬영 (12-24): 이긴 판 결과 화면(이름 새기기 + 칭호 + 다음 목표)과 으뜸 다섯 두루마리를 세 화면 크기 × 한글·영어로.
## 먹(보통)·주홍(어려움)·금박(지옥), 처음 딴 순간과 이미 딴 것, 가장 긴 이름 "한 영웅 열두 전장".
## godot --path . --rendering-driver opengl3 -s res://tools/shots/title_shot.gd -- <출력 폴더>

const SIZES := {"phone": Vector2i(720, 1280), "fold_outer": Vector2i(720, 1800), "fold_inner": Vector2i(1280, 1280)}
## [단계, 칭호 한글, 처음 딴 것인가, 다음 목표]
const CASES := [[0, "첫 승전", true, "일어선 자"], [1, "서슬 퍼런", false, "한 영웅 열두 전장"], [2, "한 영웅 열두 전장", true, "푸른 해류의 검"],
	[2, "푸른 해류의 검", true, ""]]

## 인자 둘째가 six면 여섯 장만 (칭호 큰 글 확인용 검사 한도): 한글 폰 셋, 영어 폰 금박, 한글 폴드 바깥·안쪽 금박.
const SIX := ["ko_phone_result_L0_new", "ko_phone_result_L1_known", "ko_phone_result_L2_new", "en_phone_result_L2_new",
	"ko_fold_outer_result_L2_new", "ko_fold_inner_result_L2_new", "ko_phone_rows1", "ko_phone_rows2", "en_phone_rows1", "en_phone_rows2"]
var six := false
var sv: SubViewport
var _lines: PackedStringArray = []


func _initialize() -> void:
	_run()


func _shot(path: String, tag: String) -> void:
	if six and not SIX.has(path.get_file().get_basename()):
		return
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	_lines.append("%s draw_calls=%d" % [tag, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	sv.get_texture().get_image().save_png(path)


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	six = OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "six"
	GameSettings.settings_path = GameSettings.test_path()
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var s0: StringName = yi.campaign.ids()[0]
	for lang in ["ko", "en"]:
		Loc.apply(lang)
		for sname in SIZES:
			await _one(dir, lang, sname, SIZES[sname], s0)
	FileAccess.open(dir.path_join("draws.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")
	quit()


func _one(dir: String, lang: String, sname: String, sz: Vector2i, s0: StringName) -> void:
	if sv:
		sv.free()
	sv = SubViewport.new()
	sv.size = sz
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	GameSettings.run_records = {}
	for c in CASES:  # 단계마다 으뜸 다섯에 이름·칭호를 미리 새겨 둔다 (두루마리용)
		for e in [["ㅅㅅㅎ", 251.0], ["ㄱㅁㅅ", 233.0], ["ㅎㅎㅎ", 219.0]]:
			RunRecords.submit(&"yi_sun_sin", s0, int(c[0]), e[1], 0, 0)
		var title: String = c[1]
		RunRecords.tag_entry(s0, int(c[0]), 0, title)
		RunRecords.tag_entry(s0, int(c[0]), 1, "일어선 자")
	for i in 3:
		var c: Array = CASES[i]
		var hud := Hud.new()
		hud.size = Vector2(sz)
		sv.add_child(hud)
		var st := GameState.new()
		st.result = GameState.Result.VICTORY
		st.boss_killed = true
		st.elapsed = 224.0
		st.kills = 187
		hud.state = st
		hud.stage = load("res://data/stages/%s.tres" % s0)
		var r := {"t": 224.0, "f": 0, "x": 0, "rank": 0, "nofall": true, "nohit": true, "new_best": true, "stage": s0, "level": int(c[0]),
			"title": c[1], "title_new": c[2], "goal": c[3]}
		if c[3] == "":
			r.erase("goal")
		r["title_at"] = Time.get_ticks_msec() - 120
		hud.run_record = r
		var carve := InitialsCarve.make(hud, r)
		hud.add_child(carve)
		await _shot(dir.path_join("%s_%s_result_L%d_%s.png" % [lang, sname, c[0], "new" if c[2] else "known"]), "%s %s result %d" % [lang, sname, i])
		if i == 2:
			carve.letters = PackedInt32Array([7, 7, 18])
			carve.carve()
			for k in 40:
				await process_frame
			await _shot(dir.path_join("%s_%s_result_L2_carved.png" % [lang, sname]), "%s %s carved" % [lang, sname])
		hud.free()
	if sname == "phone":  # 판 아래 줄이 더 있는 판: 영웅 열림 한 줄 (rows1), 영웅 열림 + 전장 이긴 말 (rows2, 초충도2)
		for rows in [1, 2]:
			var hud2 := Hud.new()
			hud2.size = Vector2(sz)
			sv.add_child(hud2)
			var st2 := GameState.new()
			st2.result = GameState.Result.VICTORY
			st2.boss_killed = true
			st2.elapsed = 224.0
			st2.kills = 187
			hud2.state = st2
			hud2.stage = load("res://data/stages/%s.tres" % ("chochungdo2_garden" if rows == 2 else s0))
			hud2.unlock_line = "한얼이 광개토를 불렀습니다" if lang == "ko" else "Haneol called Gwanggaeto"
			var r2 := {"t": 224.0, "f": 0, "x": 0, "rank": 0, "nofall": true, "nohit": true, "new_best": true, "stage": s0, "level": 2,
				"title": "한 영웅 열두 전장", "title_new": true, "goal": "푸른 해류의 검", "title_at": Time.get_ticks_msec() - 120}
			hud2.run_record = r2
			hud2.add_child(InitialsCarve.make(hud2, r2))
			await _shot(dir.path_join("%s_phone_rows%d.png" % [lang, rows]), "%s rows%d" % [lang, rows])
			hud2.free()
	var lost := Hud.new()  # 진 판: 칭호 없이 '다음에 노릴 것'만
	lost.size = Vector2(sz)
	sv.add_child(lost)
	var ls := GameState.new()
	ls.result = GameState.Result.DEFEAT
	ls.elapsed = 131.0
	ls.kills = 64
	lost.state = ls
	lost.stage = load("res://data/stages/%s.tres" % s0)
	lost.run_record = {"goal": "첫 승전"}
	await _shot(dir.path_join("%s_%s_defeat.png" % [lang, sname]), "%s %s defeat" % [lang, sname])
	lost.free()
	for lv in [0, 1, 2]:
		var sc := RecordScroll.new()
		sc.size = Vector2(sz)
		sv.add_child(sc)
		sc.open(s0, lv, "한산")
		for k in 30:
			await process_frame
		await _shot(dir.path_join("%s_%s_scroll_L%d.png" % [lang, sname, lv]), "%s %s scroll %d" % [lang, sname, lv])
		sc.free()
