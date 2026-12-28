extends GdUnitTestSuite
## 처음 도움말(FirstTimeTip)은 등장 그림(BossIntroCard)과 영웅 대사 그림이 걷힌 뒤에 뜬다 (12-29).

const KEYS := ["title_seen", "opening_seen", "intro_seen", "hero_picked", "hero_id", "hero_stages", "stage_picked", "want_stage_list",
	"tutorial_enabled", "tutorial_done", "coach_seen", "tips_enabled", "tips_seen", "story_enabled"]

var _saved := {}


func before_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		_saved[k] = gs.get(k)
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.tips_enabled = true
	BigBeatCueView._word = null
	SceneBeat.reset()


func after_test() -> void:
	var gs: Script = GameSettings
	for k in KEYS:
		gs.set(k, _saved[k])
	get_tree().paused = false
	FirstTimeTip.instance = null
	GameTime.reset()
	GameSettings.save_settings()


func test_a_tip_waits_unseen_and_a_showing_tip_comes_back() -> void:
	var t: FirstTimeTip = auto_free(FirstTimeTip.new())
	t.size = Vector2(720, 1280)
	add_child(t)
	var up := [true]
	t.covered = func() -> bool: return up[0]
	t.on_event(&"boss_break")
	t._process(1.0)
	assert_bool(t.is_showing()).is_false()
	assert_bool(GameSettings.tips_seen.has("boss_break")).is_false()  # 미루는 동안 쓴 것으로 적지 않는다
	up[0] = false
	t._process(0.016)
	assert_float(t.alpha()).is_equal(1.0)
	assert_bool(GameSettings.tips_seen.has("boss_break")).is_true()
	t._process(0.5)
	up[0] = true  # 뜨자마자 그림이 덮음: 숨고, 걷히면 처음부터
	t._process(1.0)
	assert_float(t.alpha()).is_equal(0.0)
	up[0] = false
	t._process(0.0)
	assert_float(t._left).is_equal(t.current.seconds)
	t._left = t.current.seconds * 0.3  # 거의 다 읽었으면 남은 만큼만
	up[0] = true
	t._process(1.0)
	up[0] = false
	t._process(0.0)
	assert_float(t._left).is_equal_approx(t.current.seconds * 0.3, 0.001)


## 실제 판: 대장이 나오면 등장 그림 → 영웅 대사 그림 → 그다음 도움말. 싸움은 안 멈춘다.
func test_the_boss_tip_comes_after_the_intro_in_a_real_run() -> void:
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.hero_stages = {}
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.coach_seen = true
	GameSettings.story_enabled = false  # 판 앞 이야기 화면 없이 바로 시작
	GameSettings.save_settings()  # 장면이 뜰 때 설정 파일을 다시 읽는다
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	GameSettings.story_enabled = true  # 싸움 중 대사는 나온다
	assert_bool(get_tree().paused).is_false()  # 멈춰 있으면 아래가 모두 헛돈다
	main.state.elapsed = Hud.STAGE_TITLE_TIME  # 전장 제목이 걷힌 뒤
	var tip := FirstTimeTip.instance
	var banner := main.get_node("HUD/BossBanner") as BossBanner
	var lines := main.hero_lines as HeroLineView
	for n: Node in [tip, banner, banner.card, lines]:
		n.set_process(false)  # 차례를 손으로 넘긴다
	banner.card.apply_effects = false  # 화면 없는 시험에서도 카드가 뜬다 (느림·무적 없이)
	assert_object(main.spawner.spawn_boss()).is_not_null()
	assert_bool(banner.card.showing()).is_true()
	SceneBeat.reset()
	tip._process(0.1)
	assert_bool(tip.is_showing()).is_false()
	banner.card._start_ms = -1  # 카드가 걷혔다. 영웅 대사가 곧 뜬다
	assert_bool(lines.boss_due()).is_true()
	tip._process(0.1)
	assert_bool(tip.is_showing()).is_false()  # 그 사이 틈에 번쩍 뜨지 않는다
	lines.say(HeroLines.Case.BOSS)
	assert_bool(lines.cut_up()).is_true()
	tip._process(0.1)
	assert_bool(tip.is_showing()).is_false()
	assert_bool(GameSettings.tips_seen.has("boss_break")).is_false()
	lines._left = 0.0
	tip._process(0.1)
	assert_str(String(tip.current.id)).is_equal("boss_break")
	assert_bool(get_tree().paused).is_false()
	main.queue_free()
	await get_tree().process_frame
