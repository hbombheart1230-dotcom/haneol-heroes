extends GdUnitTestSuite
## 처음 받은 사람의 첫 10분 (12-24): 첫 싸움까지의 차례, 막히지 않는 조작 안내, 처음 한 번 안내, 진 뒤·이긴 뒤 다음 할 일.

const TIPS := preload("res://data/tips/tips.tres")
const TUTORIAL := preload("res://data/tutorial/controls.tres")
const KEYS := ["title_seen", "opening_seen", "intro_seen", "hero_picked", "hero_id", "hero_cleared", "cleared_stages", "hero_clears",
	"level_cleared", "stage_picked", "hero_stages", "tutorial_enabled", "tutorial_done", "tutorial_seen_heroes", "coach_seen",
	"story_enabled", "want_stage_list", "seen_stories", "tips_seen", "tips_enabled", "hero_unlock_pending", "hero_unlock_seen", "full_unlocked"]

var _saved := {}


func before_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		_saved[k] = gs.get(k)
	GameSettings.settings_path = GameSettings.test_path()


func after_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		gs.set(k, _saved[k])
	FullUnlock.rules_override = null
	HeroUnlock.rules_override = null
	FirstTimeTip.instance = null
	get_tree().paused = false
	GameTime.reset()
	GameSettings.save_settings()


## 새로 깐 앱처럼 (여는 영상은 본 것으로).
func _fresh() -> Node:
	GameSettings.title_seen = false
	GameSettings.opening_seen = true
	GameSettings.intro_seen = false
	GameSettings.hero_picked = false
	GameSettings.hero_id = &""
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.hero_clears = {}
	GameSettings.level_cleared = {}
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = false
	GameSettings.story_enabled = true
	GameSettings.seen_stories = PackedStringArray()
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_tap(main.title_screen, main.title_screen.button_rect().get_center())
	return main


func _tap(screen: Node, at: Vector2) -> void:
	if screen is TitleScreen:
		screen._process(0.5)
	screen.handle_touch(0, at, true)
	screen.handle_touch(0, at, false)


func _close(main: Node) -> void:
	if main.tutorial_director and main.tutorial_director.run:
		main.tutorial_director.run.skip()
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_first_hero_goes_straight_to_the_first_battlefield() -> void:
	var main: Node = await _fresh()
	assert_bool(main.story_intro.is_open()).is_true()
	main.story_intro.finish()  # 공통 이야기를 끝까지 봄
	_tap(main.hero_select, main.hero_select.slot_rect(0).get_center())
	assert_bool(main.story_intro.is_open()).is_true()  # 본 사람에게는 영웅 이야기가 그대로 나온다
	assert_object(main.story_intro.data).is_same(main.player.hero.story)
	main.story_intro.finish()
	assert_bool(main.stage_select.is_open()).is_false()  # 열린 칸이 하나뿐인 목록은 거치지 않는다
	assert_bool(main.waiting_pick).is_false()
	assert_str(String(main.run_config.stage.id)).is_equal("hansan_1592")
	assert_bool(main.tutorial_director.running()).is_true()
	await _close(main)


func test_skipping_the_prologue_also_skips_the_story_that_follows_once() -> void:
	var main: Node = await _fresh()
	main.story_intro.t = 1.0
	_tap(main.story_intro, main.story_intro.skip_rect().get_center())
	assert_bool(main.hero_select.is_open()).is_true()
	_tap(main.hero_select, main.hero_select.slot_rect(0).get_center())
	assert_bool(main.story_intro.is_open()).is_false()
	assert_bool(main.waiting_pick).is_false()  # 바로 판
	assert_bool(GameSettings.seen_stories.has("yi_sun_sin")).is_false()  # 본 것으로 치지 않는다
	await _close(main)


func test_next_button_is_not_a_skip() -> void:
	var intro: StoryIntro = auto_free(StoryIntro.new())
	intro.size = Vector2(720, 1280)
	add_child(intro)
	intro.open(load("res://data/intro/story_intro.tres"))
	intro.t = 1.0
	_tap(intro, intro.next_rect().get_center())
	assert_bool(intro.skipped).is_false()
	_tap(intro, intro.skip_rect().get_center())
	assert_bool(intro.skipped).is_true()
	intro.open(load("res://data/intro/story_intro.tres"))
	assert_bool(intro.skipped).is_false()  # 다시 열면 처음부터


func test_someone_who_knows_the_controls_still_gets_the_list() -> void:
	var main: Node = await _fresh()
	assert_bool(main.flow.first_fight()).is_true()
	GameSettings.tutorial_seen_heroes = PackedStringArray(["yi_sun_sin"])
	assert_bool(main.flow.first_fight()).is_false()
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(["hansan_1592"])}
	assert_bool(main.flow.first_fight()).is_false()
	await _close(main)


func test_hard_lessons_let_go_after_a_while_and_easy_ones_wait() -> void:
	for s in TUTORIAL.steps:
		var hard: bool = s.event in [&"evade", &"skill_counter"]
		assert_bool(s.max_time > 0.0).override_failure_message(s.caption).is_equal(hard)
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = true
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var run: TutorialProgress = main.tutorial_director.run
	run.step_time = 500.0
	main.tutorial_director.tick(0.01)
	assert_str(String(run.current().event)).is_equal("move")  # 쉬운 단계는 기다린다
	TutorialDriver.skip_to(run, &"evade")
	run.step_time = 24.0
	main.tutorial_director.tick(0.01)
	assert_str(String(run.current().event)).is_equal("evade")
	run.step_time = 25.0
	main.tutorial_director.tick(0.01)
	assert_str(String(run.current().event)).is_equal("skill_counter")  # 못 피해도 다음으로
	assert_float(run.step_time).is_less(1.0)
	await _close(main)


func test_coach_screen_does_not_repeat_the_gestures_the_lesson_teaches() -> void:
	for m in CoachMarkList.get_default().marks:
		assert_int(m.kind).is_equal(CoachMarkData.Kind.HUD)
	for ev in [&"move", &"skill_tap", &"skill_dash"]:  # 뺀 몸짓은 조작 안내에 있다
		assert_bool(TUTORIAL.steps.any(func(s: TutorialStep) -> bool: return s.event == ev)).is_true()


func test_coach_labels_do_not_overlap_in_english_either() -> void:
	var was := Loc.english
	Loc.apply(Loc.EN)
	var bad := []
	for vp in [Vector2(720, 1280), Vector2(720, 1600), Vector2(1153, 1280)]:
		for button in [false, true]:
			var s: CoachScreen = auto_free(CoachScreen.new())
			s.size = vp
			add_child(s)
			s.list = CoachMarkList.get_default()
			s.button_enabled = button
			s.button_center = vp - Vector2(170, 300)
			s.button_radius = 110.0
			var rects := s.label_rects()
			for i in rects.size():
				if not Rect2(Vector2.ZERO, vp).encloses(rects[i]):
					bad.append([vp, button, i, rects[i]])
				for j in range(i + 1, rects.size()):
					if rects[i].intersects(rects[j]):
						bad.append([vp, button, i, j])
	Loc.apply(Loc.EN if was else Loc.KO)
	assert_array(bad).is_empty()


func _tip() -> FirstTimeTip:
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.tips_enabled = true
	BigBeatCueView._word = null
	var t: FirstTimeTip = auto_free(FirstTimeTip.new())
	t.size = Vector2(720, 1280)
	add_child(t)
	FirstTimeTip.instance = t
	return t


func test_breakable_tip_comes_when_hurt_and_only_if_never_broken() -> void:
	var t := _tip()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var f: BreakableField = auto_free(BreakableField.new())
	f.player = p
	add_child(f)
	f.setup(load("res://data/breakables/hansan_1592.tres"), Rect2(-900, -900, 1800, 1800), 3)
	f.tick(0.01)
	assert_int(t._queue.size()).is_equal(0)  # 멀쩡할 때는 조용하다
	p.health.current = int(p.health.max * 0.4)
	f.tick(0.01)
	f.tick(0.01)
	assert_int(t._queue.size()).is_equal(1)
	assert_str(String(t._queue[0].id)).is_equal("low_hp_thing")
	t._queue.clear()
	var g: BreakableField = auto_free(BreakableField.new())
	g.player = p
	add_child(g)
	g.setup(load("res://data/breakables/hansan_1592.tres"), Rect2(-900, -900, 1800, 1800), 3)
	g.break_at(0)
	g.tick(0.01)
	assert_int(t._queue.size()).is_equal(0)
	assert_bool(GameSettings.tips_seen.has("low_hp_thing")).is_true()  # 스스로 부순 사람은 이미 안다


func test_tip_band_leaves_when_the_run_ends() -> void:
	var t := _tip()
	t.on_event(&"boss_break")
	t._process(0.016)
	assert_bool(t.is_showing()).is_true()
	var hud: Hud = auto_free(Hud.new())
	hud.state = GameState.new(0.0)
	add_child(hud)
	t.reparent(hud)
	t._process(0.016)
	assert_bool(t.is_showing()).is_true()  # 싸우는 동안은 그대로
	hud.state.player_died()
	get_tree().paused = true  # 결과 판은 나무를 멈춘다
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()


func test_new_tips_are_translated_and_have_an_event() -> void:
	var was := Loc.english
	Loc.apply(Loc.EN)
	var left := []
	for t in TIPS.tips:
		if RegEx.create_from_string("[가-힣]").search(Loc.t(t.text)):
			left.append(t.id)
	Loc.apply(Loc.EN if was else Loc.KO)
	assert_array(left).is_empty()
	for ev in [&"dash_empty", &"low_hp_thing", &"boss_break", &"foe_pick"]:
		assert_object(TipRules.pick(TIPS, ev, PackedStringArray(), true)).is_not_null()


func test_defeat_says_what_the_next_try_gives() -> void:
	assert_str(DefeatHint.lesson_line(0)).is_empty()
	assert_str(DefeatHint.lesson_line(2)).contains("2")
	for n in range(1, 4):  # 줄이 서로·단추(370)와 겹치지 않는다
		for i in n:
			assert_float(DefeatHint.row_y(i, n)).is_between(282.0, 344.0)
			if i > 0:
				assert_float(DefeatHint.row_y(i, n) - DefeatHint.row_y(i - 1, n)).is_greater_equal(28.0)


func test_win_line_tells_the_truth_about_the_next_battlefield() -> void:
	var gw: HeroData = load("res://data/heroes/gwanggaeto.tres")
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var first: StageTheme = load("res://data/stages/manchuria_395.tres")
	GameSettings.full_unlocked = false
	assert_str(ResultDrawer.next_line(gw, first)).contains("열렸다")  # 구매 규칙이 꺼진 판
	var r: FullUnlockRules = FullUnlock.rules().duplicate()
	r.enabled = true
	FullUnlock.rules_override = r
	assert_str(ResultDrawer.next_line(gw, first)).contains("전체판")
	assert_str(ResultDrawer.next_line(yi, load("res://data/stages/hansan_1592.tres"))).contains("열렸다")  # 무료 칸
	assert_str(ResultDrawer.next_line(yi, load("res://data/stages/noryang_1598.tres"))).is_empty()  # 마지막 전장
	assert_str(ResultDrawer.next_line(yi, first)).is_empty()  # 원정


func test_list_points_to_the_newly_called_hero_until_met() -> void:
	HeroUnlock.rules_override = LockRig.ordered()
	var heroes: Array = [load("res://data/heroes/gwanggaeto.tres"), load("res://data/heroes/sejong.tres")]
	GameSettings.hero_unlock_seen = PackedStringArray()
	GameSettings.hero_unlock_pending = ""
	assert_str(HeroUnlock.waiting_line(heroes)).is_empty()
	GameSettings.hero_unlock_pending = "gwanggaeto"
	assert_str(HeroUnlock.waiting_line(heroes)).contains("광개토")
	GameSettings.hero_unlock_seen = PackedStringArray(["gwanggaeto"])
	assert_str(HeroUnlock.waiting_line(heroes)).is_empty()
