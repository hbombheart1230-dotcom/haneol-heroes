extends SceneTree
## 기술 단추의 패 점 (SkillStepMarks): 실제 싸움에서 0장 · 중간 · 다 참 · 변형 뒤 · 짝패 뒤 · 재사용 대기 중 전체 화면과 그리는 양.
## godot --path . -s res://tools/shots/skill_steps_shot.gd -- <출력 폴더> <폭>x<높이> <영웅> <난이도 id> [big]
## 폴드 안쪽 1080x1200 = 게임 좌표 1152x1280 (aspect expand).

var main: Node
var sv: SubViewport
var dir: String
var redraws := {"Controls": 0, "Steps": 0}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	var wh := args[1].split("x")
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = StringName(args[2])
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.story_enabled = false
	GameSettings.skill_button_enabled = args.size() > 4 and args[4] == "big"
	GameSettings.save_settings()
	sv = SubViewport.new()
	sv.size = Vector2i(int(wh[0]), int(wh[1]))
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	main = load("res://scenes/main.tscn").instantiate()
	main.run_config = main.run_config.duplicate() if main.run_config else RunConfig.new()
	main.run_config.difficulty_level = DifficultyList.get_default().level_of(StringName(args[3]))  # 아직 안 열린 난이도도
	sv.add_child(main)
	await _play(60)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	await _play(300)  # 전장 이름 띠가 걷히고 적이 다가오게
	var b: RunBuild = main.build
	var sc := player.get_node("SkillCaster") as SkillCaster
	var controls: HudLayer = main.hud.layers[1]
	var steps := controls.get_node("Steps") as SkillStepMarks
	print("[steps] 한 줄 %d칸, 난이도 %d" % [SkillRows.full(), SkillGrowthData.mode])
	await _shot("0")
	_put(b, &"tap", 2, 1)
	_put(b, &"dash", 1, 0)
	_put(b, &"charge", 0, 2)
	await _shot("1_mid")
	sc._cd[SkillCaster.Slot.TAP] = sc.kit.tap.cooldown * 0.7
	sc._cd[SkillCaster.Slot.CHARGE] = sc.kit.charge.cooldown * 0.5
	await _shot("2_mid_cooldown")
	controls.draw.connect(func() -> void: redraws["Controls"] += 1)
	steps.draw.connect(func() -> void: redraws["Steps"] += 1)
	await _play(300)
	print("[steps] 300틀 다시 그린 수 %s" % redraws)
	await _calls(steps, "점")
	var n := SkillRows.full()
	_put(b, &"tap", n - 2, n - 1)
	_put(b, &"dash", n - 1, n)
	await _shot("3_two_full")
	_put(b, &"charge", n, n - 2)
	await _calls(steps, "테")
	b.apply(FormSides.cards(b.hero, &"tap")[0])
	await _shot("4_form")
	for slot: StringName in [&"dash", &"charge"]:
		b.apply(FormSides.cards(b.hero, slot)[1])
	for u in b.hero.major_pool.upgrades.filter(func(c: UpgradeDef) -> bool: return c.pair.size() == 2).slice(0, 1):
		b.apply(u)
	sc._cd[SkillCaster.Slot.DASH] = sc.kit.dash.cooldown * 0.6
	await _shot("5_pair_cooldown")
	quit()


## 틀을 넘기며 패 고르기가 뜨면 바로 고른다 (장면이 멈추지 않게).
func _play(n: int) -> void:
	for i in n:
		if main.is_choosing():
			main.seal_choice.pick(0)
		await process_frame


func _put(b: RunBuild, slot: StringName, wide: int, many: int) -> void:
	for u in b.hero.upgrade_pool.upgrades:
		if u.row != &"" and u.mods[0].target == slot:
			for i in (wide if u.row == &"wide" else many):
				b.apply(u)


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("%s/%s.png" % [dir, what])


## 같은 멈춘 장면에서 표시를 끄고 켠 그리기 호출 수.
func _calls(steps: SkillStepMarks, what: String) -> void:
	paused = true
	var got := []
	for on: bool in [false, true, false, true]:
		steps.visible = on
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		got.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	paused = false
	print("[steps] 그리기 호출 %s: 끔·켬·끔·켬 %s" % [what, got])
