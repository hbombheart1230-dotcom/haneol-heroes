extends SceneTree
## 처음 받은 사람이 만나는 화면을 차례로 찍는다 (첫 10분, 12-24).
## godot --path . --resolution 720x1280 -s res://tools/shots/first_ten_shot.gd -- <출력 폴더> [ko|en]
## 영웅 고르기 → 화면 안내 → 안내 단계들 (마무리에 허수아비가 날아가는 여섯 장) → 안내 띠 넷 → 진 결과 → 이긴 결과 넷 → 전장 목록 (자물쇠 인장) → 난이도 단추 안 (지금·안).
## 설정은 따로 된 파일에 쓴다.

var sv: SubViewport
var dir := "user://"


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String, wait := 3) -> void:
	await _frames(wait)
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("[first_ten] ", name)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	var lang := a[1] if a.size() > 1 else "ko"
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = "user://first_ten_shot.cfg"
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.heroes_all_open = false
	GameSettings.language = lang
	GameSettings.save_settings()
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	Loc.apply(lang)
	await _frames(20)
	await _shot("1_hero_select")
	var sel: HeroSelect = main.hero_select
	var c := sel.slot_rect(0).get_center()
	sel.handle_touch(0, c, true)
	sel.handle_touch(0, c, false)
	for i in 300:
		if not sel.is_open():
			break
		await process_frame
	if main.story_intro.is_open():
		main.story_intro.finish()
	await _frames(40)
	await _shot("3_coach")
	main.coach_screen.close()
	await _frames(20)
	await _shot("4_walk")
	var run: TutorialProgress = main.tutorial_director.run
	run.pass_step()
	await _frames(30)
	await _shot("4b_crowd_0")
	Engine.time_scale = 0.12  # 소프트웨어 그리기는 한 틀이 길다: 날아가는 사이를 찍게 느리게
	(main.player.get_node("SkillCaster") as SkillCaster).cast(SkillCaster.Slot.TAP)
	for i in range(1, 9):
		await _shot("4b_crowd_%d" % i, 1)
	Engine.time_scale = 1.0
	while not run.is_done() and run.current().event != &"skill_counter":
		run.pass_step()
	await _frames(20)
	await _shot("5_counter")
	run.pass_step()
	await _frames(5)
	await _shot("6_upgrade")
	run.skip()
	for i in 240:
		if not main.tutorial_overlay.is_open():
			break
		await process_frame
	var tip := FirstTimeTip.instance
	for id: String in ["dash_empty", "low_hp_thing", "boss_break", "foe_pick"]:
		for t in tip.list.tips:
			if String(t.id) == id:
				tip.current = t
				tip._left = 5.0
				await _shot("7_tip_" + id)
	tip._left = 0.0
	main.player.hit_log.total = 7
	main.player.hit_log.counts[&"attack"] = 5
	main.player.hit_log.final_cause = &"attack"
	main.state.player_died()
	for i in 400:
		if not main.hud.result_hold and not main.state.is_playing():
			break
		await process_frame
	await _frames(20)
	await _shot("8_defeat")
	paused = true
	await _wins()
	await _lists(main)
	quit()


## 이긴 결과: 새 영웅 줄 / 다음 전장 열림 / 다음 전장은 전체판 / 그 위에 칭호까지 (feat/titles-29와 합친 판에서만 칭호가 보인다).
func _wins() -> void:
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	GameSettings.full_unlocked = false
	var layer := CanvasLayer.new()  # 뒤의 진 판을 덮는다
	layer.layer = 90
	sv.add_child(layer)
	var back := ColorRect.new()
	back.color = Color(0.1, 0.14, 0.17)
	back.size = Vector2(720, 1280)
	layer.add_child(back)
	for row: Array in [["10_win_new_hero", "yi_sun_sin", "hansan_1592", true, false], ["11_win_next_open", "yi_sun_sin", "hansan_1592", false, false],
			["12_win_next_paid", "gwanggaeto", "manchuria_395", false, false], ["13_win_next_paid_title", "gwanggaeto", "manchuria_395", false, true],
			["14_win_next_open_title", "yi_sun_sin", "hansan_1592", false, true]]:
		var hud := Hud.new()
		hud.size = Vector2(720, 1280)
		var p := Player.new()
		p.hero = load("res://data/heroes/%s.tres" % row[1])
		hud.player = p
		var st := GameState.new()
		st.result = GameState.Result.VICTORY
		st.boss_killed = true
		st.elapsed = 245.0
		st.kills = 187
		hud.state = st
		hud.stage = load("res://data/stages/%s.tres" % row[2])
		if row[3]:
			hud.unlock_line = HeroUnlock.call_line(load("res://data/heroes/gwanggaeto.tres"))
		var rec := {"t": 245.0, "f": 0, "x": 12, "rank": 0, "nofall": true, "nohit": false, "new_best": true, "stage": StringName(row[2]), "level": 0}
		if row[4]:
			rec.merge({"title": "첫 승전", "title_new": true, "goal": "일어선 자", "title_at": 0})
		hud.run_record = rec
		layer.add_child(hud)
		hud.add_child(InitialsCarve.make(hud, rec))
		await _shot(row[0], 8)
		hud.free()
		p.free()
	layer.free()


func _lists(main: Node) -> void:
	var list: StageSelect = main.stage_select
	GameSettings.tips_seen.append("stage_seal")
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(["hansan_1592"])}
	GameSettings.level_cleared = {"yi_sun_sin/0": PackedStringArray(["hansan_1592"])}
	GameSettings.hero_unlock_pending = "gwanggaeto"
	list.open(main.player.hero, CampaignProgress.new(main.stages, GameSettings.hero_cleared), HeroUnlock.open_heroes(main.playable_heroes()))
	await _shot("9_list_after_win", 10)
	list.press(-10)
	await _shot("9b_lock_seal_pressed")
	# 난이도 단추 (안 마): 한 번도 못 이긴 사람이 누르면 — 지금은 구매 창, 안은 여는 조건 한 줄
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	GameSettings.hero_unlock_pending = ""
	list.open(main.player.hero, CampaignProgress.new(main.stages, GameSettings.hero_cleared), HeroUnlock.open_heroes(main.playable_heroes()))
	list.press(-4)
	await _shot("15_plan_ma_now")
	list.purchase_panel.close()
	var hard := DifficultyList.get_default().entry(&"hard")
	list._say("%s: %s" % [Loc.t(hard.title), Loc.t(hard.unlock_hint)])
	await _shot("16_plan_ma_new")
