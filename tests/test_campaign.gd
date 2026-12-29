extends GdUnitTestSuite
## 전장 목록 (CampaignProgress): 시간 순으로 앞을 이겨야 다음이 열림, 아직 없는 무대는 곧 열림,
## 자기 전장을 다 이기면 원정, 옛 저장(cleared_stages) 옮기기, 영웅별 이긴 기록 저장.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _stages(ids: Array) -> Array[StageTheme]:
	var out: Array[StageTheme] = []
	for id in ids:
		var st := StageTheme.new()
		st.id = StringName(id)
		out.append(st)
	return out


func test_every_hero_has_three_slots_starting_at_home() -> void:
	for id: String in HEROES:
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		assert_object(h.campaign).override_failure_message(id).is_not_null()
		assert_int(h.campaign.slots.size()).is_greater_equal(3)
		assert_str(String(h.campaign.slots[0].id)).is_equal(String(h.home_stage))


func test_states_follow_the_timeline() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var ids := yi.campaign.ids()
	var p := CampaignProgress.new(_stages([ids[0], ids[1], ids[2]]), {})
	assert_int(p.state(yi, 0)).is_equal(CampaignProgress.State.OPEN)
	assert_int(p.state(yi, 1)).is_equal(CampaignProgress.State.LOCKED)
	p.cleared = {"yi_sun_sin": PackedStringArray([String(ids[0])])}
	assert_int(p.state(yi, 0)).is_equal(CampaignProgress.State.CLEARED)
	assert_int(p.state(yi, 1)).is_equal(CampaignProgress.State.OPEN)
	assert_int(p.state(yi, 2)).is_equal(CampaignProgress.State.LOCKED)
	assert_str(String(p.current(yi))).is_equal(String(ids[1]))
	assert_bool(p.expedition_open(yi)).is_true()  # 사용자 2026-12-07: 자기 1장을 이기면 원정 (expedition_needs = 1)
	p.cleared = {}
	assert_bool(p.expedition_open(yi)).is_false()
	assert_str(String(CampaignProgress.next_of(yi, ids[0]))).is_equal(String(ids[1]))
	assert_str(String(CampaignProgress.next_of(yi, ids[2]))).is_equal("")


func test_unbuilt_stages_are_coming_and_do_not_block_expedition() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var ids := yi.campaign.ids()
	var p := CampaignProgress.new(_stages([ids[0]]), {})
	assert_int(p.state(yi, 1)).is_equal(CampaignProgress.State.COMING)
	assert_bool(p.expedition_open(yi)).is_false()  # 아무것도 안 이김
	p.cleared = {"yi_sun_sin": PackedStringArray([String(ids[0])])}
	assert_bool(p.expedition_open(yi)).is_true()  # 만든 전장을 다 이김
	assert_bool(p.has_cleared(load("res://data/heroes/sejong.tres"), ids[0])).is_false()  # 기록은 영웅마다


func test_old_save_moves_to_the_owner_hero() -> void:
	var heroes: Array[HeroData] = []
	for id: String in HEROES:
		heroes.append(load("res://data/heroes/%s.tres" % id))
	var got := CampaignProgress.migrate(heroes, PackedStringArray(["hansan_1592", "chochungdo"]), {})
	assert_bool(PackedStringArray(got["yi_sun_sin"]).has("hansan_1592")).is_true()
	assert_bool(PackedStringArray(got["shin_saimdang"]).has("chochungdo")).is_true()
	assert_bool(got.has("sejong")).is_false()


func test_hero_cleared_is_saved_and_loaded() -> void:
	var path := GameSettings.test_path()
	GameSettings.hero_cleared = {}
	assert_bool(GameSettings.mark_hero_cleared(&"sejong", &"gyeongbokgung_1433")).is_true()
	assert_bool(GameSettings.mark_hero_cleared(&"sejong", &"gyeongbokgung_1433")).is_false()
	GameSettings.save_settings(path)
	GameSettings.hero_cleared = {}
	GameSettings.load_settings(path)
	assert_bool(PackedStringArray(GameSettings.hero_cleared.get("sejong", PackedStringArray())).has("gyeongbokgung_1433")).is_true()
	GameSettings.hero_cleared = {}


func test_records_keep_best_level_and_fastest_win() -> void:
	GameSettings.stage_records = {}
	GameSettings.record_run(&"sejong", &"gyeongbokgung_1433", 6, false, 120.0)
	GameSettings.record_run(&"sejong", &"gyeongbokgung_1433", 9, true, 250.0)
	GameSettings.record_run(&"sejong", &"gyeongbokgung_1433", 7, true, 230.0)
	var r := GameSettings.record_of(&"sejong", &"gyeongbokgung_1433")
	assert_int(int(r["level"])).is_equal(9)
	assert_float(float(r["time"])).is_equal(230.0)
	var sejong: HeroData = load("res://data/heroes/sejong.tres")
	assert_str(StageCardDrawer.record_line(sejong, &"gyeongbokgung_1433")).is_equal("가장 높은 경지 9  ·  가장 빨리 3:50")
	GameSettings.stage_records = {}


func test_result_buttons_are_two_and_separate() -> void:
	var v := Vector2(720, 1280)
	assert_bool(ResultDrawer.replay_rect(v).intersects(ResultDrawer.list_rect(v))).is_false()
	assert_str(String(RunEnd.action_at(v, ResultDrawer.list_rect(v).get_center()))).is_equal("list")
	assert_str(String(RunEnd.action_at(v, ResultDrawer.replay_rect(v).get_center()))).is_equal("replay")
	assert_str(String(RunEnd.action_at(v, Vector2(10, 10)))).is_equal("")


## 칭호가 뜬 이긴 판에서만 단추가 내려가고, 내려간 자리가 그대로 눌린다 (12-29).
func test_result_buttons_move_down_only_with_a_title() -> void:
	var v := Vector2(720, 1280)
	var hud: Hud = auto_free(Hud.new())
	hud.state = GameState.new()
	hud.state.result = GameState.Result.VICTORY
	assert_float(ResultDrawer.down(hud)).is_equal(0.0)
	hud.run_record = {"title": "지옥을 건넌 자"}
	assert_float(ResultDrawer.down(hud)).is_equal(ResultDrawer.TITLE_DOWN)
	for lower: Rect2 in [ResultDrawer.replay_rect(v, ResultDrawer.TITLE_DOWN), ResultDrawer.list_rect(v, ResultDrawer.TITLE_DOWN)]:
		assert_bool(ResultDrawer._panel(v).grow(-12.0).encloses(lower)).is_true()
		assert_str(String(RunEnd.action_at(v, Vector2(lower.get_center().x, lower.end.y - 3.0), hud))).is_not_empty()
	hud.state.result = GameState.Result.DEFEAT
	assert_float(ResultDrawer.down(hud)).is_equal(0.0)


func test_stage_select_locks_coming_and_expedition_views_other_heroes() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id: String in HEROES:
		all.append(load("res://data/heroes/%s.tres" % id))
	var real: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		real.append(load("res://data/stages/%s.tres" % id))
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var picked := []
	sel.stage_picked.connect(func(id: StringName) -> void: picked.append(id))
	sel.open(yi, CampaignProgress.new(real, {}), all)
	assert_bool(sel.highlight(0)).is_true()
	assert_bool(sel.press(1)).is_false()  # 곧 열림
	assert_bool(sel.press(-2)).is_false()  # 원정은 아직
	sel.open(yi, CampaignProgress.new(real, {"yi_sun_sin": PackedStringArray(["hansan_1592"])}), all)
	assert_bool(sel.highlight(0)).is_false()  # 이겼으면 더 빛나지 않는다
	assert_bool(sel.press(-2)).is_true()  # 만든 전장을 다 이김 → 원정
	assert_bool(sel.expedition).is_true()
	assert_object(sel.view_hero).is_not_same(yi)
	var other: StringName = sel.view_hero.campaign.slots[0].id
	assert_bool(sel.press(0)).is_true()  # 다른 영웅의 첫 전장을 지금 영웅으로
	assert_str(String(picked[0])).is_equal(String(other))


func test_expedition_next_hero_button_is_a_big_touch_target_like_the_portrait() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id: String in HEROES:
		all.append(load("res://data/heroes/%s.tres" % id))
	var real: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		real.append(load("res://data/stages/%s.tres" % id))
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	sel.open(yi, CampaignProgress.new(real, {"yi_sun_sin": PackedStringArray(["hansan_1592"])}), all)
	assert_int(sel.what_at(sel.next_rect().get_center())).is_equal(-99)  # 원정 보기가 아니면 없다
	sel.press(-2)
	var r := sel.next_rect()
	assert_float(r.size.y).is_greater_equal(88.0)  # 손가락 닿는 크기
	assert_float(r.end.x).is_less_equal(720.0 - 23.0)
	assert_bool(r.intersects(sel.card_rect(0))).is_false()
	assert_int(sel.what_at(r.get_center())).is_equal(-3)
	var first := sel.view_hero
	assert_bool(sel.handle_touch(0, r.get_center(), true)).is_false()
	assert_bool(sel.handle_touch(0, r.get_center(), false)).is_true()  # 단추도 다음 영웅으로
	assert_object(sel.view_hero).is_not_same(first)
	var second := sel.view_hero
	assert_bool(sel.press(-3)).is_true()  # 초상 누름과 같은 일
	assert_object(sel.view_hero).is_not_same(second)


func test_every_first_win_raises_tier_including_away() -> void:
	var saved := [GameSettings.hero_cleared, GameSettings.hero_clears, GameSettings.cleared_stages, GameSettings.stage_records]
	GameSettings.hero_cleared = {}
	GameSettings.hero_clears = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.stage_records = {}
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var sejong: HeroData = load("res://data/heroes/sejong.tres")
	var away: StringName = sejong.campaign.slots[0].id
	# 의도된 규칙 (사용자 2026-11-24 "깰수록 성장하는 게 좋지"): 자기 전장이든 원정이든 처음 이긴 전장마다 +1
	RunEnd.apply(yi, yi.home_stage, 5, false, 100.0)  # 지면 그대로
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(0)
	RunEnd.apply(yi, yi.home_stage, 6, true, 220.0)  # 자기 전장 첫 승: +1
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(1)
	RunEnd.apply(yi, yi.home_stage, 7, true, 210.0)  # 다시 이겨도 그대로
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(1)
	RunEnd.apply(yi, away, 5, true, 200.0)  # 원정 첫 승도 +1
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(2)
	assert_bool(PackedStringArray(GameSettings.hero_cleared.get("yi_sun_sin", PackedStringArray())).has(String(away))).is_true()
	RunEnd.apply(yi, away, 6, true, 190.0)  # 원정도 다시 이기면 그대로
	assert_int(int(GameSettings.hero_clears.get("yi_sun_sin", 0))).is_equal(2)
	GameSettings.hero_cleared = saved[0]
	GameSettings.hero_clears = saved[1]
	GameSettings.cleared_stages = saved[2]
	GameSettings.stage_records = saved[3]


func test_stage_select_builds_the_portrait_circle_once() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	sel.open(yi, CampaignProgress.new([], {}), [yi])
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(sel._head_pts.size()).is_equal(40)
	var first := sel._head_pts
	sel.queue_redraw()
	await get_tree().process_frame
	assert_int(sel._head_pts.size()).is_equal(40)  # 다시 그려도 늘지 않는다
	assert_vector(sel._head_pts[0]).is_equal(first[0])
