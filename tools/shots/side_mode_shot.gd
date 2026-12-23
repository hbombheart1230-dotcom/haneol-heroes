extends SceneTree
## 곁 모드 촬영 (메인 12-23): ui = 전장 고르기의 단추 줄 · 펼친 모드 칸 · 결과 화면 (새 기록 / 으뜸 기록),
## fight = 끝없는 싸움 벌판에서 영웅이 모든 패를 끝까지 익힌 채 (순신은 형 여덟) 기술 네 칸을 차례로 쓴 순간 + 그리는 양.
## enter = 진짜 게임의 전장 고르기에서 단추 줄 → 모드 칸(번호)을 눌러 판이 열리는지 (열린 모드·전장을 enter.txt에).
## godot --path . --rendering-driver opengl3 --resolution 720x1280 -s res://tools/shots/side_mode_shot.gd -- <ui|fight> <출력 폴더> [영웅 id]

const AllCards := preload("res://tools/sim/all_cards.gd")

var sv: SubViewport
var _lines: PackedStringArray = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[1] if args.size() > 1 else "user://"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	if args.size() > 0 and args[0] == "enter":
		_enter(dir, int(args[2]) if args.size() > 2 else 0)
	elif args.size() > 0 and args[0] == "fight":
		_fight(dir, args[2] if args.size() > 2 else "yi_sun_sin")
	else:
		_ui(dir)


func _shot(path: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)


func _ui(dir: String) -> void:
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	GameSettings.run_records = {}
	GameSettings.hero_clears = {}
	GameSettings.hero_cleared = {}
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	var real: Array[StageTheme] = []
	for id in yi.campaign.ids():
		if ResourceLoader.exists("res://data/stages/%s.tres" % id):
			real.append(load("res://data/stages/%s.tres" % id))
	var sel := StageSelect.new()
	sel.size = Vector2(720, 1280)
	sv.add_child(sel)
	await process_frame
	sel.open(yi, CampaignProgress.new(real, {}), all)
	await _shot(dir.path_join("side_1_stage_list.png"))
	sel.press(StageSelectSide.WHAT)
	await _shot(dir.path_join("side_2_panel_first_time.png"))
	RunRecords.recording = true
	SideRecords.submit(SideMode.data(SideMode.ENDLESS), yi.id, {"t": 343.8, "k": 931, "r": 5})
	StageSelectSide.panel(sel).open(yi)
	await _shot(dir.path_join("side_3_panel_with_record.png"))
	SideMode.data(SideMode.HUNT).ready = true  # 적장 사냥이 준비됐을 때의 모습 (지금 판에는 안 보인다)
	StageSelectSide.panel(sel).hide()
	await _shot(dir.path_join("side_4_stage_list_two_modes.png"))
	StageSelectSide.panel(sel).open(yi)
	await _shot(dir.path_join("side_5_panel_two_modes.png"))
	SideMode.data(SideMode.HUNT).ready = false
	sel.free()
	var hud := Hud.new()
	hud.size = Vector2(720, 1280)
	sv.add_child(hud)
	var st := GameState.new()
	st.result = GameState.Result.DEFEAT
	st.elapsed = 402.0
	st.kills = 1140
	hud.state = st
	hud.stage = load("res://data/stages/survival_field.tres")
	hud.side_result = {"mode": SideMode.ENDLESS, "values": {"t": 402.0, "k": 1140, "r": 6}, "new": true, "best": {"t": 402.0, "k": 1140, "r": 6}, "before": {}}
	await _shot(dir.path_join("side_6_result_new_record.png"))
	hud.side_result = {"mode": SideMode.ENDLESS, "values": {"t": 251.0, "k": 702, "r": 4}, "new": false, "best": {"t": 402.0, "k": 1140, "r": 6}, "before": {}}
	await _shot(dir.path_join("side_7_result.png"))
	GameSettings.run_records = {}
	quit()


func _fight(dir: String, hero: String) -> void:
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = &"survival_field"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	SideMode.active = SideMode.ENDLESS
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var player: Player = null
	for i in 240:
		await process_frame
		player = main.get_node_or_null("Player") as Player
		if player:
			player.grant_invulnerability(9999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var idle0 := await _idle(main, dir, hero)
	var skip := (OS.get_cmdline_user_args()[3] if OS.get_cmdline_user_args().size() > 3 else "").split("+", false)  # 끌 큰 변형 id들 (그리는 양 표), nomajor = 전부
	var n := _learn(main.build, main.progress.stacks, skip)
	SkillGrowthData.top_open = true
	caster.apply_kit(main.build.hero.kit)
	for i in 360:  # 졸병이 화면에 찰 때까지
		await _step(main, dir, hero)
	_lines.append("hero %s cards %d skip %s side_mode %s card_free %s idle_draw %d idle_after %d" % [hero, n, "+".join(skip), SideMode.of(main),
		CardFree.on, idle0, await _idle(main, dir, hero)])
	for name: String in ["tap", "dash", "charge", "counter"]:
		var slot: int = {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}[name]
		player.facing = Vector2.UP
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		caster.reset_cooldown(slot)
		caster.cast(slot, 1.0)
		var peak := 0
		for k in 3:  # 세 순간: 터진 직후·한창·끝 무렵
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 220:
				await _step(main, dir, hero)
				peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			await RenderingServer.frame_post_draw
			if k == 1 or OS.get_environment("HH_SHOT_FEW") != "1":  # HH_SHOT_FEW=1: 기술마다 한창인 한 장만 (그림 검사용)
				root.get_texture().get_image().save_png(dir.path_join("fight_%s_%s_%d.png" % [hero, name, k]))
		var sk := SkillGrowthData.get_default().scaled_def(caster.def_of(slot))
		var reach := PackedStringArray()
		for p in ["radius", "outer_radius", "max_radius", "length"]:
			if p in sk and typeof(sk.get(p)) == TYPE_FLOAT and float(sk.get(p)) > 0.0:
				reach.append("%s=%d" % [p, roundi(float(sk.get(p)))])
		_lines.append("%s draw_max=%d stage=%d %s" % [name, peak, SkillGrowthData.get_default().stage_of(sk.vfx_level), " ".join(reach)])
		for k in 120:
			await _step(main, dir, hero)
	var f := FileAccess.open(dir.path_join("fight_%s.txt" % hero), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines) + "\n")
	print("\n".join(_lines))
	quit()


var _card_shot := false


## 한 프레임. 패 고르기가 뜨면 한 번만 찍고 (범위 패의 "가장 넓음" 글이 보인다) 첫 장을 골라 닫는다 — 싸움 사진이 가려지지 않게.
func _step(main: Node, dir: String, hero: String) -> void:
	await process_frame
	if not is_instance_valid(main) or not main.is_choosing():
		return
	if not _card_shot:
		_card_shot = true
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("fight_%s_cards.png" % hero))
	if main.is_choosing():
		main.seal_choice.pick(0)


## 기술을 안 쓸 때 60프레임의 가장 많은 draw call (바닥·적·화면 글).
func _idle(main: Node, dir: String, hero: String) -> int:
	var peak := 0
	for i in 60:
		await _step(main, dir, hero)
		peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	return peak


## AllCards.learn과 같되 skip의 큰 변형은 건너뛴다 (nomajor = 큰 변형 전부).
func _learn(build: RunBuild, stacks: Dictionary, skip: PackedStringArray) -> int:
	if skip.is_empty():
		return AllCards.learn(build, stacks)
	var n := 0
	for pool: UpgradePool in [build.hero.upgrade_pool, build.hero.major_pool]:
		if pool == null or (pool == build.hero.major_pool and skip.has("nomajor")):
			continue
		for u in pool.upgrades:
			if u == null or skip.has(String(u.id)):
				continue
			var top := BranchLock.top(build.hero.upgrade_pool, u, stacks) if pool == build.hero.upgrade_pool else u.max_stacks
			while int(stacks.get(u.id, 0)) < top and not build.card_capped(u, 1):
				build.apply(u)
				stacks[u.id] = int(stacks.get(u.id, 0)) + 1
				n += 1
	return n


## 진짜 게임 (main.tscn): 전장 고르기 → 곁 모드 단추 줄 → i번째 칸. 열린 판의 모드·전장을 적고 찍는다.
func _enter(dir: String, i: int) -> void:
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for k in 120:
		await process_frame
	var sel: StageSelect = main.stage_select
	var out := PackedStringArray(["list_open %s modes %s" % [sel != null and sel.visible, ",".join(SideMode.shown().map(func(d: SideModeData) -> String: return String(d.id)))]])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("enter_1_list.png"))
	sel.press(StageSelectSide.WHAT)
	for k in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("enter_2_panel.png"))
	var panel := StageSelectSide.panel(sel)
	var d: SideModeData = panel.modes[i] if panel and i < panel.modes.size() else null
	out.append("pick %d %s locked %s" % [i, d.id if d else &"?", SideMode.locked(d.id) if d else false])
	if d:
		panel.pick(i)
	for k in 420:
		await process_frame
		main = current_scene if current_scene else main
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("enter_3_run.png"))
	if OS.get_cmdline_user_args().size() > 3 and OS.get_cmdline_user_args()[3] == "result":  # 가만히 서서 쓰러질 때까지 (패는 첫 장) → 진짜 결과 화면
		var n := 0
		while n < 20000 and (main.state.is_playing() or main.is_choosing()):
			n += 1
			await process_frame
			main = current_scene if current_scene else main
			if main.is_choosing():
				main.seal_choice.pick(0)
		for k in 240:  # 쓰러지는 연출 뒤 결과 판
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("enter_4_result_%s.png" % (d.id if d else &"x")))
		out.append("result after %d frames elapsed %.0f" % [n, main.state.elapsed])
	var st: StageTheme = main.run_config.stage if main.get("run_config") else null
	out.append("after: list_visible %s side_mode %s stage %s playing %s enemies %d" % [main.stage_select.visible, SideMode.of(main),
		st.id if st else &"?", main.state.is_playing(), main.get_tree().get_nodes_in_group(Enemy.GROUP).size()])
	var f := FileAccess.open(dir.path_join("enter.txt"), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(out) + "\n")
	print("\n".join(out))
	quit()
