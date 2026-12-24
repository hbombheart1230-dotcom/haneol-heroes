extends GdUnitTestSuite
## 첫 10분 둘째 묶음 (12-24): 연타 마무리에 허수아비 여럿이 한 방에, 싸움 먼저 값 (기본 끔), 새 안내 띠가 정말 그때 뜨는지, 이긴 패의 자물쇠 인장.

const KEYS := ["title_seen", "opening_seen", "intro_seen", "hero_picked", "hero_id", "hero_cleared", "cleared_stages", "hero_clears",
	"level_cleared", "stage_picked", "stage_id", "hero_stages", "tutorial_enabled", "tutorial_done", "tutorial_seen_heroes", "coach_seen",
	"story_enabled", "want_stage_list", "seen_stories", "tips_seen", "tips_enabled", "full_unlocked", "fight_first", "difficulty_id", "test_open_all"]

var _saved := {}


func before_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		_saved[k] = gs.get(k)
	GameSettings.settings_path = GameSettings.test_path()
	BigBeatCueView._word = null
	SceneBeat.reset()


func after_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		gs.set(k, _saved[k])
	FullUnlock.rules_override = null
	get_tree().paused = false
	GameTime.reset()
	GameSettings.save_settings()


func _main(hero: StringName, lesson: bool) -> Node:
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = hero
	GameSettings.hero_stages = {}
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = not lesson
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = true
	GameSettings.tips_enabled = true
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	return main


func _close(main: Node) -> void:
	if main.tutorial_director and main.tutorial_director.run:
		main.tutorial_director.run.skip()
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


# --- 허수아비 여럿 ---

func test_finisher_blows_the_whole_crowd_away_for_every_hero() -> void:
	for hero in [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]:
		var main: Node = await _main(hero, true)
		var dir: TutorialDirector = main.tutorial_director
		TutorialDriver.skip_to(dir.run, &"skill_tap")
		assert_int(dir.sparring.crowd.size()).override_failure_message(hero).is_equal(5)
		var all: Array = dir.sparring.crowd.duplicate()
		all.append(dir.sparring.enemy)
		for e: Enemy in all:  # 앞의 톡톡톡으로는 쓰러지지 않는다
			assert_bool(TutorialSparring.is_practice(e)).is_true()
			e.health.damage(int(e.health.max * 0.6))
		dir.tick(1.0 / 60.0)
		assert_bool(all.all(func(e: Enemy) -> bool: return not e.health.is_dead())).is_true()
		var sc := main.player.get_node("SkillCaster") as SkillCaster
		sc.cast(SkillCaster.Slot.TAP)
		for i in 240:
			if dir.run.current().event != &"skill_tap":
				break
			await get_tree().physics_frame
		assert_str(String(dir.run.current().event)).override_failure_message(hero).is_equal("skill_dash")
		assert_bool(all.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).health.is_dead())).override_failure_message(hero).is_true()
		var flying := all.filter(func(e: Variant) -> bool: return is_instance_valid(e) and (e as Enemy).launch.active()).size()
		assert_int(flying).override_failure_message("%s: %d 날아감" % [hero, flying]).is_greater_equal(5)
		assert_int(main.state.kills).is_equal(0)  # 처치 수에 안 든다
		assert_int(main.progress.pending).is_equal(0)
		for i in 150:  # 내닫기 연습 상대는 잠시 뒤 다시 하나만
			await get_tree().physics_frame
		assert_object(dir.sparring.enemy).override_failure_message(hero).is_not_null()
		assert_int(dir.sparring.crowd.size()).is_equal(0)
		assert_int(EnemyFling.kill_live).is_equal(0)
		await _close(main)


func test_skipping_during_the_crowd_clears_it() -> void:
	var main: Node = await _main(&"yi_sun_sin", true)
	var dir: TutorialDirector = main.tutorial_director
	TutorialDriver.skip_to(dir.run, &"skill_tap")
	var all: Array = dir.sparring.crowd.duplicate()
	dir.run.skip()
	assert_int(dir.sparring.crowd.size()).is_equal(0)
	assert_bool(all.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).is_queued_for_deletion())).is_true()
	await _close(main)


# --- 싸움 먼저 (안 가, 기본 끔) ---

func _tap(screen: Node, at: Vector2) -> void:
	screen.handle_touch(0, at, true)
	screen.handle_touch(0, at, false)


func _fresh() -> Node:
	GameSettings.title_seen = false
	GameSettings.opening_seen = true
	GameSettings.intro_seen = false
	GameSettings.hero_picked = false
	GameSettings.hero_id = &""
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.level_cleared = {}
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = true
	GameSettings.tutorial_done = false
	GameSettings.tutorial_seen_heroes = PackedStringArray()
	GameSettings.coach_seen = true
	GameSettings.story_enabled = true
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.title_screen._process(0.5)
	_tap(main.title_screen, main.title_screen.button_rect().get_center())
	return main


func test_fight_first_is_off_by_default() -> void:
	assert_bool(GameSettings.fight_first).is_false()
	var main: Node = await _fresh()
	assert_bool(main.story_intro.is_open()).is_true()
	await _close(main)


func test_fight_first_moves_the_prologue_behind_the_first_fight() -> void:
	GameSettings.fight_first = true
	var main: Node = await _fresh()
	assert_bool(main.story_intro.is_open()).is_false()
	assert_bool(main.hero_select.is_open()).is_true()
	_tap(main.hero_select, main.hero_select.slot_rect(0).get_center())
	assert_bool(main.story_intro.is_open()).is_false()
	assert_bool(main.waiting_pick).is_false()  # 바로 첫 전장
	assert_bool(GameSettings.intro_seen).is_false()
	await _close(main)
	GameSettings.back_to_stage_list()  # 결과 화면 "전장 목록"
	GameSettings.save_settings()
	var again: Node = load("res://scenes/main.tscn").instantiate()
	add_child(again)
	await get_tree().process_frame
	assert_bool(again.story_intro.is_open()).is_true()  # 이제 한얼 이야기
	assert_object(again.story_intro.data).is_same(again.flow.prologue)
	again.story_intro.finish()
	assert_bool(GameSettings.intro_seen).is_true()
	assert_bool(again.stage_select.is_open()).is_true()
	await _close(again)


# --- 새 안내 띠가 그때 뜬다 (실제 판의 신호로) ---

func _shown() -> String:
	var t := FirstTimeTip.instance
	for i in 3:
		t._process(0.016)
	return String(t.current.id) if t.current else ""


func test_dash_tip_on_the_first_blocked_flick() -> void:
	var main: Node = await _main(&"yi_sun_sin", false)
	var p: Player = main.player
	p.dash.charges = 1
	assert_bool(p.request_dash(Vector2.RIGHT)).is_true()
	assert_str(_shown()).is_empty()  # 나간 내닫기엔 안 뜬다
	p.dash.charges = 0
	assert_bool(p.request_dash(Vector2.LEFT)).is_false()
	assert_str(_shown()).is_equal("dash_empty")
	await _close(main)


func test_break_bar_tip_when_the_boss_arrives() -> void:
	var main: Node = await _main(&"yi_sun_sin", false)
	assert_str(_shown()).is_empty()
	var b: Enemy = main.spawner.spawn_boss()
	assert_object(b).is_not_null()
	assert_float(BossBreak.ratio(b)).is_greater_equal(0.0)
	var t := FirstTimeTip.instance
	assert_bool(t._queue.any(func(x: TipData) -> bool: return x.id == &"boss_break")).is_true()
	SceneBeat.reset()  # 등장 장면이 끝난 뒤
	assert_str(_shown()).is_equal("boss_break")
	await _close(main)


func test_pick_tip_only_for_the_throwing_heroes_when_an_elite_joins() -> void:
	for row in [[&"yi_sun_sin", false], [&"gwanggaeto", false], [&"sejong", true], [&"shin_saimdang", true]]:
		var main: Node = await _main(row[0], false)
		assert_object(main.spawner.spawn_elite(main.player.global_position + Vector2(200, 0))).is_not_null()
		var t := FirstTimeTip.instance
		var queued := t._queue.any(func(x: TipData) -> bool: return x.id == &"foe_pick")
		assert_bool(queued).override_failure_message(row[0]).is_equal(row[1])
		if row[1]:
			SceneBeat.reset()
			assert_str(_shown()).is_equal("foe_pick")
		await _close(main)


# --- 이긴 패의 자물쇠 인장 ---

func _list(owned: bool, cleared: Array) -> StageSelect:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	GameSettings.full_unlocked = owned
	GameSettings.test_open_all = false
	GameSettings.difficulty_id = &"normal"
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(cleared)}
	var stages: Array[StageTheme] = []
	for id in yi.campaign.ids():
		stages.append(load("res://data/stages/%s.tres" % id))
	for id in cleared:
		DifficultyUnlock.mark(yi.id, 0, StringName(id))
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	sel.open(yi, CampaignProgress.new(stages, GameSettings.hero_cleared), [])
	return sel


func test_won_card_shows_the_next_difficulty_behind_a_lock_without_a_purchase_window() -> void:
	var sel := _list(false, ["hansan_1592"])
	assert_object(sel.seal_of(0)).is_null()  # 바로 뛸 수 있는 인장은 아니다
	assert_object(sel.shut_seal_of(0)).is_not_null()
	assert_str(String(sel.shut_seal_of(0).id)).is_equal("hard")
	assert_object(sel.shut_seal_of(1)).is_null()  # 아직 못 이긴 명량엔 없다
	var at := StageCardSeal.rect(sel.card_rect(0)).get_center()
	var picked := [0]
	sel.stage_picked.connect(func(_id: StringName) -> void: picked[0] += 1)
	_tap(sel, at)
	assert_bool(sel.purchase_panel.visible).is_false()
	assert_int(picked[0]).is_equal(0)
	assert_str(sel.notice).contains("한산도를 이겨서")
	assert_str(sel.notice).contains("전체판")
	assert_str(String(GameSettings.difficulty_id)).is_equal("normal")


func test_lock_seal_is_gone_before_a_win_and_after_buying() -> void:
	assert_object(_list(false, []).shut_seal_of(0)).is_null()
	var sel := _list(true, ["hansan_1592"])
	assert_object(sel.shut_seal_of(0)).is_null()
	assert_object(sel.seal_of(0)).is_not_null()  # 샀으면 예전 그대로 누를 수 있는 인장


func test_lock_seal_opens_as_soon_as_the_purchase_window_closes_with_it_bought() -> void:
	var sel := _list(false, ["hansan_1592"])
	sel.purchase_panel.open("")
	GameSettings.full_unlocked = true
	sel.purchase_panel.close()
	assert_object(sel.shut_seal_of(0)).is_null()
	assert_object(sel.seal_of(0)).is_not_null()


func test_lock_seal_opens_when_a_late_answer_confirms_the_purchase() -> void:
	var sel := _list(false, ["hansan_1592"])
	assert_object(sel.shut_seal_of(0)).is_not_null()
	GameSettings.full_unlocked = true  # 창은 이미 닫혔는데 늦게 확인됨
	assert_object(sel.shut_seal_of(0)).is_null()
	assert_object(sel.seal_of(0)).is_not_null()


func test_seal_hint_waits_while_a_new_hero_line_is_up() -> void:
	var was := [GameSettings.hero_unlock_pending, GameSettings.hero_unlock_seen]
	GameSettings.hero_unlock_seen = PackedStringArray()
	GameSettings.tips_enabled = true
	GameSettings.tips_seen = PackedStringArray()
	var sel := _list(true, ["hansan_1592"])
	var all: Array[HeroData] = [load("res://data/heroes/gwanggaeto.tres")]
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.hero_unlock_pending = "gwanggaeto"
	sel.open(sel.hero, sel.progress, all)
	assert_bool(GameSettings.tips_seen.has(String(StageCardSeal.TIP))).is_false()  # 못 본 것을 본 것으로 적지 않는다
	GameSettings.hero_unlock_pending = ""
	sel.open(sel.hero, sel.progress, all)
	assert_bool(GameSettings.tips_seen.has(String(StageCardSeal.TIP))).is_true()
	GameSettings.hero_unlock_pending = was[0]
	GameSettings.hero_unlock_seen = was[1]


func test_a_real_defeat_fills_the_next_try_line() -> void:
	var lessons := GameSettings.lesson_heroes
	GameSettings.lesson_heroes = PackedStringArray()
	var main: Node = await _main(&"yi_sun_sin", false)
	assert_str(main.hud.lesson_line).is_empty()
	main.state.player_died()
	assert_str(main.hud.lesson_line).contains("1")
	await _close(main)
	GameSettings.lesson_heroes = lessons


func test_breaking_a_thing_takes_a_waiting_tip_out_of_the_line() -> void:
	var main: Node = await _main(&"yi_sun_sin", false)
	main.player.health.current = int(main.player.health.max * 0.4)
	main.breakables.tick(0.01)
	var t := FirstTimeTip.instance
	assert_bool(t._queue.any(func(x: TipData) -> bool: return x.id == &"low_hp_thing")).is_true()
	main.breakables.break_at(0)
	assert_str(_shown()).is_empty()
	await _close(main)
