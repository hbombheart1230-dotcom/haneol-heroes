extends GdUnitTestSuite
## 처음 한 번 뜨는 안내 (FirstTimeTip): 규칙(TipRules)·데이터(tips.tres)·띠 동작·판 연결.

const LIST := preload("res://data/tips/tips.tres")

var _saved_seen: PackedStringArray
var _saved_enabled: bool


func before_test() -> void:
	_saved_seen = GameSettings.tips_seen
	_saved_enabled = GameSettings.tips_enabled
	GameSettings.settings_path = GameSettings.test_path()  # 시험이 진짜 저장 파일을 건드리지 않게
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.tips_enabled = true
	BigBeatCueView._word = null  # 앞 시험이 남긴 필살 답 글에 비켜 주지 않게


func after_test() -> void:
	GameSettings.tips_seen = _saved_seen
	GameSettings.tips_enabled = _saved_enabled
	FirstTimeTip.instance = null


func _tip() -> FirstTimeTip:
	var t: FirstTimeTip = auto_free(FirstTimeTip.new())
	t.list = LIST
	t.size = Vector2(720, 1280)
	add_child(t)
	return t


func test_data_is_korean_two_lines_and_fits_the_screen() -> void:
	assert_int(LIST.tips.size()).is_greater(0)
	var ids := {}
	for t in LIST.tips:
		assert_bool(ids.has(t.id)).override_failure_message("id 겹침: %s" % t.id).is_false()
		ids[t.id] = true
		assert_str(t.text).is_not_empty()
		var lines := t.text.split("\n")
		assert_int(lines.size()).is_between(1, 2)
		for line in lines:
			var w := UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			assert_float(w).override_failure_message("너무 긴 줄: %s (%d px)" % [line, w]).is_less_equal(680.0)
		assert_float(t.seconds).is_between(2.0, 8.0)


func test_pick_returns_the_unseen_tip_for_its_event_only() -> void:
	var seen := PackedStringArray()
	assert_str(String(TipRules.pick(LIST, &"pair_candidate", seen, true).id)).is_equal("pair_candidate")
	assert_object(TipRules.pick(LIST, &"nothing", seen, true)).is_null()
	assert_object(TipRules.pick(LIST, &"pair_candidate", PackedStringArray(["pair_candidate"]), true)).is_null()
	assert_object(TipRules.pick(LIST, &"pair_candidate", seen, false)).is_null()  # 안내 끔
	assert_object(TipRules.pick(null, &"pair_candidate", seen, true)).is_null()


func test_a_later_event_cancels_a_tip_that_is_no_longer_needed() -> void:
	var c := TipRules.cancelled_by(LIST, &"walk_spent", PackedStringArray())
	assert_array(Array(c)).is_equal(["walk_filled"])
	assert_int(TipRules.cancelled_by(LIST, &"walk_spent", PackedStringArray(["walk_filled"])).size()).is_equal(0)
	assert_int(TipRules.cancelled_by(LIST, &"zone", PackedStringArray()).size()).is_equal(0)


func test_tip_shows_once_and_is_remembered() -> void:
	var t := _tip()
	t.on_event(&"summon_ready")
	t._process(0.016)
	assert_bool(t.is_showing()).is_true()
	assert_bool(GameSettings.tips_seen.has("summon_ready")).is_true()  # 띄운 순간 본 것으로
	t._left = 0.0
	t._process(0.016)
	t.on_event(&"summon_ready")  # 같은 일이 또 와도
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()


func test_events_during_a_block_are_dropped_not_shown_late() -> void:
	var t := _tip()
	var blocked := [true]
	t.blocked = func() -> bool: return blocked[0]
	t.on_event(&"boss_wall")  # 조작 안내 중
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()
	assert_bool(GameSettings.tips_seen.has("boss_wall")).is_false()  # 본 것으로 안 친다
	blocked[0] = false
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()  # 쌓아 두었다 늦게 뜨지 않는다
	t.on_event(&"boss_wall")  # 다음에 진짜 올 때 뜬다
	t._process(0.016)
	assert_bool(t.is_showing()).is_true()


func test_a_queued_tip_cancelled_before_it_shows_is_skipped() -> void:
	var t := _tip()
	t.on_event(&"pair_candidate")
	t.on_event(&"summon_ready")  # 둘이 줄 섬: 앞의 것이 뜬 동안 뒤의 것이 기다린다
	t._process(0.016)
	assert_str(String(t.current.id)).is_equal("pair_candidate")
	GameSettings.mark_tip_seen(&"summon_ready")  # 기다리는 사이 본 것이 됨
	t._left = 0.0
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()  # 줄에서 뽑았지만 건너뜀
	GameSettings.tips_enabled = false
	t.on_event(&"pair_candidate")
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()


func test_only_real_walls_carry_the_wall_tip() -> void:
	for id in ["hansan/bamboo_wall", "gyeongbok/palisade", "chochungdo/vine_fence"]:
		assert_str(String((load("res://data/enemies/draw/%s.tres" % id) as EnemyAttackData).tip_event)).is_equal("boss_wall")
	for id in ["chochungdo/tadpoles", "manchuria/ring_riders"]:  # 호로 에워싸는 것은 벽이 아니다
		assert_str(String((load("res://data/enemies/draw/%s.tres" % id) as EnemyAttackData).tip_event)).is_empty()


func test_band_leaves_the_timer_and_other_top_bands_free() -> void:
	var t := _tip()
	var top := t.size.y * t.y_ratio - t.band_height * 0.5
	assert_float(top).is_greater(280.0)  # 시계·처치 수(y 200 안쪽)와 짝 띠(0.2 ± 38)보다 아래


func test_disabled_tips_never_show() -> void:
	GameSettings.tips_enabled = false
	var t := _tip()
	t.on_event(&"pair_candidate")
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()


func test_walk_spent_before_filled_skips_the_walk_tip() -> void:
	var t := _tip()
	t.on_event(&"walk_spent")  # 이미 가득 찬 채 내닫아 쳐 봤다
	t.on_event(&"walk_filled")
	t._process(0.016)
	assert_bool(t.is_showing()).is_false()
	assert_bool(GameSettings.tips_seen.has("walk_filled")).is_true()


func test_pair_candidate_tip_shows_once_on_normal() -> void:
	SynergyState.level = 0  # 보통 판 (짝패는 사용자 2026-12-02 결정으로 보통부터)
	var t := _tip()
	FirstTimeTip.instance = t
	var b := RunBuild.new()
	b.hero = load("res://data/heroes/yi_sun_sin.tres")
	var wet: SynergyDef = null
	for s in b.hero.upgrade_pool.synergies:
		if s.id == &"yi_wet_tide":
			wet = s
	var other: UpgradeDef = null
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == wet.needs[1]:
			other = u
	var c: UpgradeCards = auto_free(UpgradeCards.new())
	c.size = Vector2(720, 1280)
	c.build = b
	add_child(c)
	var picks: Array[UpgradeDef] = [other]
	c.open(picks, false, {wet.needs[0]: 1}, 1)  # 짝 상대 하나를 가진 채 나머지가 후보에
	t._process(0.016)
	assert_bool(t.is_showing()).is_true()
	assert_str(String(t.current.id)).is_equal("pair_candidate")
	assert_bool(GameSettings.tips_seen.has("pair_candidate")).is_true()
	assert_object(TipRules.pick(LIST, &"pair_candidate", GameSettings.tips_seen, true)).is_null()  # 다음엔 안 뜬다
	SynergyState.level = 0


func test_notify_without_an_instance_is_a_no_op() -> void:
	FirstTimeTip.instance = null
	FirstTimeTip.notify(&"pair_candidate")  # 붙어 있지 않아도 안전
	assert_bool(GameSettings.tips_seen.has("pair_candidate")).is_false()


func test_hidden_during_pause_and_fades_out() -> void:
	var t := _tip()
	t.on_event(&"pair_candidate")
	t._process(0.016)
	assert_float(t.alpha()).is_equal(1.0)
	t._left = 0.1  # 끝 fade_time 안
	assert_float(t.alpha()).is_between(0.0, 1.0)
	t._left = 0.0
	assert_float(t.alpha()).is_equal(0.0)


func test_walk_signals_from_the_hero_reach_the_tip_in_a_real_run() -> void:
	var saved := [GameSettings.title_seen, GameSettings.opening_seen, GameSettings.hero_picked, GameSettings.hero_id,
		GameSettings.tutorial_enabled, GameSettings.tutorial_done]
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.stage_picked = false  # 앞 묶음이 남의 전장을 골라 두면 원정 안내(summon_ready)가 먼저 뜬다
	GameSettings.hero_stages = {}
	GameSettings.tutorial_enabled = false  # 조작 안내가 안내 띠를 막지 않게
	GameSettings.tutorial_done = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var tip: FirstTimeTip = FirstTimeTip.instance
	assert_object(tip).is_not_null()
	# 두 띠는 화면 전체 크기여야 한다 (0이면 안내 글이 왼쪽 맨 위에 잘려 나온다)
	var hud := tip.get_parent() as Control
	assert_float(hud.size.x).is_greater(0.0)
	assert_vector(tip.size).is_equal(hud.size)
	var banners := hud.get_children().filter(func(c: Node) -> bool: return c is SynergyBanner)
	assert_int(banners.size()).is_equal(1)
	assert_vector((banners[0] as SynergyBanner).size).is_equal(hud.size)
	var sc := main.player.get_node("SkillCaster") as SkillCaster
	sc.dash_auto.walk.filled.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(tip.is_showing()).is_true()
	assert_str(String(tip.current.id)).is_equal("walk_filled")
	main.queue_free()
	GameSettings.title_seen = saved[0]
	GameSettings.opening_seen = saved[1]
	GameSettings.hero_picked = saved[2]
	GameSettings.hero_id = saved[3]
	GameSettings.tutorial_enabled = saved[4]
	GameSettings.tutorial_done = saved[5]


## 필살 답 글이 떠 있는 동안: 새 안내는 기다리고, 떠 있던 안내는 숨었다가 남은 시간을 이어서 보인다 (메인 12-24).
func test_tips_wait_for_the_answer_text() -> void:
	var t := _tip()
	t.on_event(&"summon_ready")
	t._process(0.016)
	assert_float(t.alpha()).is_greater(0.0)
	var left := t._left
	var word: BigBeatCueView = auto_free(BigBeatCueView.new())
	word.stagger_word = "빙 돌아 다리를 묶어라"
	word._done = 3.0
	word.set_process(false)
	add_child(word)
	BigBeatCueView._word = weakref(word)
	t.on_event(&"pair_candidate")
	t._process(1.0)
	assert_float(t.alpha()).is_equal(0.0)
	assert_float(t._left).is_equal(left)
	assert_bool(GameSettings.tips_seen.has("pair_candidate")).is_false()
	word._done = 0.0  # 글이 걷힘
	t._process(0.016)
	assert_float(t.alpha()).is_greater(0.0)
	assert_str(String(t.current.id)).is_equal("summon_ready")
	BigBeatCueView._word = null
