extends SceneTree
## 영어 화면에서 글이 넘칠 위험이 있는 일곱 곳을 몇 장으로 모아 찍는다 (영문판 넘침 확인).
## HH_LANG=en godot --path . --resolution 720x1280 -s res://tools/shots/english_shots.gd -- <출력 폴더>
## 파일: skill_a·skill_b (기술 단추·반격 외침·쿨타임 원 이름), cards_a·b·c (강화 패), settings, stages_a·b (전장 카드),
## shouts (우두머리 외침·뽑기 기술·물결 띠), story (이야기 줄).

const HEROES: Array[StringName] = [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]
## 크기: HH_SHOT_SIZE=WxH (기본 720x1280). 접이식 겉 화면(길쭉) 480x1200, 안쪽(정사각형에 가까움) 840x900.
var W := 720
var H := 1280

var sv: SubViewport
var dir := ""


func _initialize() -> void:
	var sz := OS.get_environment("HH_SHOT_SIZE").split("x")
	if sz.size() == 2:
		W = int(sz[0])
		H = int(sz[1])
	_run()


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw


func _fresh_viewport(size := Vector2i(W, H)) -> void:
	if sv:
		sv.queue_free()
	sv = SubViewport.new()
	sv.size = size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(0.36, 0.42, 0.34)
	bg.size = Vector2(size)
	sv.add_child(bg)


func _grab() -> Image:
	await _frames()
	return sv.get_texture().get_image()


## 그림들을 가로(또는 세로)로 붙여 한 장으로.
func _sheet(name: String, imgs: Array, vertical: bool = false) -> void:
	var w := 0
	var h := 0
	for im: Image in imgs:
		w = w + im.get_width() if not vertical else maxi(w, im.get_width())
		h = maxi(h, im.get_height()) if not vertical else h + im.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var at := Vector2i.ZERO
	for im: Image in imgs:
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), at)
		at += Vector2i(0, im.get_height()) if vertical else Vector2i(im.get_width(), 0)
	out.save_png(dir.path_join(name + ".png"))
	print("[english-shot] ", name)


func _run() -> void:
	dir = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	Loc.apply(Loc.EN)
	print("[english-shot] english=", Loc.english, " sample=", Loc.t("설정"))
	await _skills()
	await _cards()
	await _settings()
	await _stages()
	await _shouts()
	await _story()
	await _title()
	await _intro()
	await _buy()
	await _result()
	quit()


## 기술 단추: 켬(단추 이름 + 반격 외침)·끔(쿨타임 원 이름·조작 글)을 화면 아래쪽만 잘라 영웅 둘씩.
func _skills() -> void:
	var crops: Array = []
	for hero in HEROES:
		GameSettings.settings_path = GameSettings.test_path()
		GameSettings.title_seen = true
		GameSettings.opening_seen = true
		GameSettings.hero_picked = true
		GameSettings.hero_id = hero
		GameSettings.hero_stages = {}
		GameSettings.stage_picked = false
		GameSettings.tutorial_enabled = false
		GameSettings.tutorial_done = true
		GameSettings.story_enabled = false
		GameSettings.language = Loc.EN
		_fresh_viewport()
		var main: Node = load("res://scenes/main.tscn").instantiate()
		sv.add_child(main)
		await _frames(30)
		var sc := main.player.get_node("SkillCaster") as SkillCaster
		var tc := main.get_node("TouchController") as TouchController
		tc.skill_button_enabled = true
		sc._counter_left = sc.kit.counter_window
		var on := await _grab()
		sc._counter_left = 0.0
		tc.skill_button_enabled = false
		sc._cd[SkillCaster.Slot.TAP] = sc.kit.tap.cooldown * 0.5
		var off := await _grab()
		var band := Rect2i(0, int(H * 0.62), W, H - int(H * 0.62))
		crops.append(on.get_region(band))
		crops.append(off.get_region(Rect2i(0, H - 300, W, 300)))
		main.queue_free()
		await _frames(2)
	_sheet("skill_a", crops.slice(0, 4), true)
	_sheet("skill_b", crops.slice(4, 8), true)


## 강화 패: 영웅별 첫 쪽(일반)과 큰 변형 몇 쪽, 두 장씩 나란히.
func _cards() -> void:
	_fresh_viewport()
	var cards := UpgradeCards.new()
	cards.size = Vector2(W, H)
	sv.add_child(cards)
	await _frames()
	var shots: Array = []
	for pick in [[0, false], [0, true], [1, false], [2, false], [3, false], [2, true]]:
		var hero: HeroData = load("res://data/heroes/%s.tres" % HEROES[pick[0]])
		var pool: UpgradePool = hero.major_pool if pick[1] else hero.upgrade_pool
		var choice: Array[UpgradeDef] = []
		for u in _longest(pool.upgrades, 3):
			choice.append(u)
		cards.open(choice, pick[1], {choice[0].id: 1})
		cards._age = 1.0
		shots.append(await _grab())
	cards.queue_free()
	_sheet("cards_a", shots.slice(0, 2))
	_sheet("cards_b", shots.slice(2, 4))
	_sheet("cards_c", shots.slice(4, 6))


## 영어 설명이 가장 긴 패 n장 (넘침이 가장 잘 보이게).
func _longest(ups: Array, n: int) -> Array:
	var sorted := ups.duplicate()
	sorted.sort_custom(func(a: UpgradeDef, b: UpgradeDef) -> bool:
		return (Loc.t(a.title) + Loc.t(a.description)).length() > (Loc.t(b.title) + Loc.t(b.description)).length())
	return sorted.slice(0, n)


func _settings() -> void:
	_fresh_viewport()
	var s := SettingsScreen.new()
	s.size = Vector2(W, H)
	sv.add_child(s)
	await _frames()
	s.open()
	var img := await _grab()
	s.close()
	_sheet("settings", [img])


func _stages() -> void:
	_fresh_viewport()
	var screen := StageSelect.new()
	screen.size = Vector2(W, H)
	sv.add_child(screen)
	await _frames()
	var all: Array[HeroData] = []
	for id in HEROES:
		all.append(load("res://data/heroes/%s.tres" % id))
	var stages: Array[StageTheme] = []
	var cleared := {}
	for h in all:
		var ids := PackedStringArray()
		for sl in h.campaign.slots:
			stages.append(load("res://data/stages/%s.tres" % sl.id))
			ids.append(String(sl.id))
		cleared[String(h.id)] = ids
	GameSettings.hero_cleared = cleared
	var shots: Array = []
	for h in all:
		screen.open(h, CampaignProgress.new(stages, cleared), all)
		shots.append(await _grab())
	GameSettings.hero_cleared = {}
	screen.queue_free()
	_sheet("stages_a", shots.slice(0, 2))
	_sheet("stages_b", shots.slice(2, 4))


## 우두머리 외침(seal_label)·뽑기 기술(draw_name)·부름(call_label) 중 영어가 가장 긴 것들 + 물결 띠 (일곱째 + 중간 우두머리).
func _shouts() -> void:
	_fresh_viewport()
	var words := _po_fields(["seal_label", "draw_name", "call_label", "label"])
	words.sort_custom(func(a: String, b: String) -> bool: return Loc.t(a).length() > Loc.t(b).length())
	var fx := FxLayer.new()
	sv.add_child(fx)
	for i in mini(words.size(), 10):
		fx.add_label(Vector2(200 + (i % 2) * 320, 140 + (i / 2) * 120), words[i], Color(0.75, 0.14, 0.1))
	fx.set_process(false)
	var canvas := Control.new()
	canvas.size = Vector2(W, H)
	sv.add_child(canvas)
	var wb := WaveBanner.new()
	wb.request(6, true)
	wb.tick(0.0, false)
	wb.tick(0.3, false)
	canvas.draw.connect(func() -> void: wb.draw(canvas, canvas.size))
	canvas.queue_redraw()
	for f in 3:
		fx.queue_redraw()
		await process_frame
	_sheet("shouts", [await _grab()])


## data/i18n/en/*.po에서 이 필드에서 온 열쇠들.
func _po_fields(fields: Array) -> Array:
	var out: Array = []
	for p in Loc.po_files():
		var src := ""
		for line in FileAccess.get_file_as_string(p).split("\n"):
			if line.begins_with("#: "):
				src = line
			elif line.begins_with("msgid \"") and line.length() > 8:
				for f in fields:
					if src.contains(":" + f + " ") or src.ends_with(":" + f):
						out.append(line.substr(7, line.length() - 8).c_unescape())
						break
	return out


## 이야기: 첫 이야기에서 줄이 가장 많은 장면, 영웅 이야기 중 가장 긴 줄이 있는 장면 (글이 다 써진 순간).
func _story() -> void:
	var shots: Array = []
	for path in ["res://data/intro/story_intro.tres", "res://data/intro/story_shin_saimdang.tres"]:
		_fresh_viewport()
		var d: IntroData = load(path)
		var intro := StoryIntro.new()
		intro.size = Vector2(W, H)
		sv.add_child(intro)
		intro.open(d)
		intro.set_process(false)
		var best := 0
		for i in d.slides.size():
			if _slide_len(d.slides[i]) > _slide_len(d.slides[best]):
				best = i
		var s: IntroSlide = d.slides[best]
		intro.t = intro.timeline.slide_start(best) + s.duration * 0.9
		intro.queue_redraw()
		shots.append(await _grab())
		intro.queue_free()
	_sheet("story", shots)


func _slide_len(s: IntroSlide) -> int:
	var m := 0
	for l in s.lines:
		m = maxi(m, Loc.t(l).length())
	return m * 10 + s.lines.size()


## 제목 화면.
func _title() -> void:
	_fresh_viewport()
	var t := TitleScreen.new()
	t.size = Vector2(W, H)
	sv.add_child(t)
	t.open()
	await _frames(40)
	_sheet("title", [await _grab()])


## 우두머리 등장 카드: 영어 이름이 가장 긴 소개 셋을 한 카드에 (무리 카드) + 혼자 가장 긴 것.
func _intro() -> void:
	var list: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		if f.ends_with(".tres"):
			var d := load("res://data/enemies/" + f) as EnemyData
			if d and d.intro:
				list.append(d)
	list.sort_custom(func(a: EnemyData, b: EnemyData) -> bool:
		return (Loc.t(a.display_name) + Loc.t(a.intro.title) + Loc.t(a.intro.line)).length() > (Loc.t(b.display_name) + Loc.t(b.intro.title) + Loc.t(b.intro.line)).length())
	var shots: Array = []
	for group in [list.slice(0, 3), list.slice(0, 1)]:
		_fresh_viewport()
		var card := BossIntroCard.new()
		card.size = Vector2(W, H)
		card.apply_effects = false
		sv.add_child(card)
		card.set_process(false)
		card.entries.assign(group)
		card._start_ms = 0
		card._len = card.feel.total()
		card._elapsed = card._len * 0.55
		card.queue_redraw()
		shots.append(await _grab())
	_sheet("intro", shots)


## 사지 않은 영웅 전장·난이도·원정을 눌렀을 때 구매 물음 (영어 글).
func _buy() -> void:
	_fresh_viewport()
	var screen := StageSelect.new()
	screen.size = Vector2(W, H)
	sv.add_child(screen)
	await _frames()
	var hero: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var stages: Array[StageTheme] = []
	for sl in hero.campaign.slots:
		stages.append(load("res://data/stages/%s.tres" % sl.id))
	screen.open(hero, CampaignProgress.new(stages, {}), [hero])
	await _frames()
	screen._ask_to_buy(Loc.t("%s의 나머지는 전체판에서 열립니다") % Loc.t("순신"))
	await _frames(4)
	_sheet("buy", [await _grab()])


## 결과 판: 우두머리 격파 승리와 쓰러짐.
func _result() -> void:
	var shots: Array = []
	for victory in [true, false]:
		GameSettings.settings_path = GameSettings.test_path()
		GameSettings.title_seen = true
		GameSettings.opening_seen = true
		GameSettings.hero_picked = true
		GameSettings.hero_id = &"yi_sun_sin"
		GameSettings.tutorial_enabled = false
		GameSettings.tutorial_done = true
		GameSettings.story_enabled = false
		GameSettings.language = Loc.EN
		_fresh_viewport()
		var main: Node = load("res://scenes/main.tscn").instantiate()
		sv.add_child(main)
		await _frames(30)
		var st: GameState = main.state
		st.result = GameState.Result.VICTORY if victory else GameState.Result.DEFEAT
		st.boss_killed = victory
		st.kills = 187
		st.elapsed = 212.0
		main.hud.result_hold = false
		main.hud.queue_redraw()
		shots.append(await _grab())
		main.queue_free()
		await _frames(2)
	_sheet("result", shots)
