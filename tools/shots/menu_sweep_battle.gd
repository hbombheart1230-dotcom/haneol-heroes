extends SceneTree
## 전투 화면의 글과 단추를 한국어·영어, 네 화면 크기로 (12-24 메뉴 훑기): 전장 이름 띠, 보통 싸움(손 모드·기술 단추), 물결 알림, 처음 안내,
## 대장 띠·등장 소개, 멈춤(설정), 쓰러짐 결과. 한 판을 띄워 두고 크기만 바꿔 가며 찍는다. 판 하나 = 크기 넷 (폰·폴드 안쪽은 낱장도),
## 문제는 findings_battle.txt, 글마다 크기·대비는 texts_battle.tsv.
## godot --path . --rendering-driver opengl3 -s res://tools/shots/menu_sweep_battle.gd -- <출력 폴더> [ko+en] [전장] [영웅]

const State := preload("res://tools/ui/menu_state.gd")
const Check := preload("res://tools/ui/menu_check.gd")
const Sizes := preload("res://tools/ui/text_sizes.gd")
const Sweep := preload("res://tools/shots/menu_sweep.gd")

var out := "user://"
var sv: SubViewport
var main: Node
var lang := "ko"
var _lines := PackedStringArray()
var _texts := PackedStringArray([Sizes.HEAD])


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	var stage := StringName(a[2] if a.size() > 2 else "hansan_1592")
	var hero := StringName(a[3] if a.size() > 3 else "yi_sun_sin")
	State.begin()
	for l in (a[1] if a.size() > 1 else "ko+en").split("+"):
		lang = l
		await _one(stage, hero)
	Loc.apply(Loc.KO)
	State.end()
	FileAccess.open(out.path_join("findings_battle.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")
	FileAccess.open(out.path_join("texts_battle.tsv"), FileAccess.WRITE).store_string("\n".join(_texts) + "\n")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _one(stage: StringName, hero: StringName) -> void:
	State.fresh()
	ShotStage.skip_menus(stage, hero)
	GameSettings.want_stage_list = false
	GameSettings.language = lang
	GameSettings.save_settings()
	Loc.apply(lang)
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	main = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	await _frames(20)
	Loc.apply(lang)
	var hud: Hud = main.hud
	var player: Player = main.player
	player.grant_invulnerability(9999.0)
	main.state.elapsed = 0.6
	await _shoot("title_band", func() -> void: main.state.elapsed = 0.6)
	main.state.elapsed = 74.0
	await _frames(90)
	await _shoot("fight")
	GameSettings.skill_button_enabled = true
	main.get_node("TouchController").set_skill_button_enabled(true)
	await _shoot("fight_button")
	GameSettings.skill_button_enabled = false
	main.get_node("TouchController").set_skill_button_enabled(false)
	hud.on_level_up(7)
	(main.get_node("HUD/ComboCounter") as ComboCounter).add_hits(38)
	await _shoot("level_up", func() -> void: hud.on_level_up(7))
	var tip := FirstTimeTip.instance
	for t: TipData in (tip.list.tips if tip else []):
		await _shoot("tip_%s" % t.id, func() -> void:
			tip.current = t
			tip._left = 3.0)
	if tip:
		tip._left = 0.0
	for w in main.spawner.waves.data.waves.size():
		if w in [0, 3, main.spawner.waves.data.waves.size() - 1]:
			await _shoot("wave_%d" % w, func() -> void:
				hud.on_wave_announce(w, w > 0)
				hud._wave_banner.tick(0.3, false, false)
				hud._wave_banner.tick(0.3, false, false))
	main.spawner.spawn_boss()
	var card: BossIntroCard = (main.get_node("HUD/BossBanner") as BossBanner).card
	await _frames(3)
	await _shoot("boss_intro", func() -> void:
		card._start_ms = 1
		card._elapsed = card._len - card.feel.fold_time - 0.1)
	card._elapsed = card._len
	await _frames(150)
	await _shoot("boss_fight")
	(main.settings as SettingsScreen).open()
	await _shoot("pause")
	main.settings.close()
	await _cards_pause()
	paused = false
	player.hit_log.total = 7
	player.hit_log.counts = {&"attack": 5, &"contact": 2}
	player.hit_log.final_cause = &"mark"
	main.state.result = GameState.Result.DEFEAT
	hud.result_hold = false
	(main.get_node("HUD/ComboCounter") as ComboCounter).stop()  # 진짜 판 끝처럼
	await _shoot("defeat")
	paused = false
	main.free()
	sv.free()
	await _frames(2)


## 패 고르는 중 → 그 위에 설정 (SettingsCover: 패가 비켰다 돌아온다).
func _cards_pause() -> void:
	var ups: Array[UpgradeDef] = main.build.hero.upgrade_pool.upgrades.slice(0, 3)
	main.seal_choice.open(ups, main.player.global_position, false, {})
	main.seal_choice.cards._age = 1.0
	await _shoot("cards")
	main.settings.open()
	await _shoot("cards_pause")
	main.settings.close()
	main.seal_choice.close()


## 크기 넷으로 (찍기 직전마다 set_up으로 그 순간을 다시 만든다).
func _shoot(name: String, set_up: Callable = Callable()) -> void:
	var shots: Array[Image] = []
	for size_name: String in State.SIZES:
		sv.size = State.SIZES[size_name]
		await _frames(3)
		if set_up.is_valid():
			set_up.call()
		var log: Array[Dictionary] = await Check.capture(sv)
		for f in Check.run(log, Vector2(sv.size), true):
			_lines.append("%s | %s | %s | %s | %s | %s" % [f["kind"], lang, size_name, name, f["text"], f["detail"]])
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		_texts.append_array(Sizes.rows(log, img, lang, size_name, name))
		if size_name in ["phone", "inner"]:
			img.save_png(out.path_join("%s_battle_%s_%s.png" % [lang, name, size_name]))
		shots.append(img)
	Sweep.board(shots).save_jpg(out.path_join("%s_battle_%s.jpg" % [lang, name]), 0.88)
