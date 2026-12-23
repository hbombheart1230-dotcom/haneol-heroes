extends GdUnitTestSuite
## 대장 바로의 패 길 (RushPath, 시험판): 갈래로 입어도 경지·장 수는 표와 같고 반대 갈래 일반 패는 없다. 섞어서 = 표 그대로.
## 직접 고르기 = 표의 장 수만큼 창. 묻는 것은 손으로 켠 판만, 한 번 고르면 다시 하기에서 안 묻는다.


func after_test() -> void:
	RushPath.reset()
	BossRush.armed = false
	HitRecordLog.force = false
	SkillGrowthData.mode = -1
	get_tree().paused = false
	GameTime.reset()


func _wear(k: String, way: StringName) -> Array:
	var p: Player = auto_free(Player.new())
	p.hero = load("res://data/heroes/%s.tres" % k.get_slice("/", 0))
	add_child(p)
	var build := RunBuild.new()
	build.begin(p, null, null)
	var progress := RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	SkillGrowthData.mode = 0  # 보통
	var row: Dictionary = BossRush.table().rows[k]
	if way == &"":
		BossRush.grow(progress, build, row)
	else:
		RushPath.grow(progress, build, row, way)
	return [progress, build, row]


func test_every_branch_wears_the_tables_level_and_count() -> void:
	for k: String in BossRush.table().rows:
		var h := load("res://data/heroes/%s.tres" % k.get_slice("/", 0)) as HeroData
		assert_int(h.upgrade_pool.branches.size()).is_equal(2)
		for br in h.upgrade_pool.branches:
			var got := _wear(k, br.id)
			var progress: RunProgress = got[0]
			var why := "%s %s %s" % [k, br.id, progress.stacks]
			print("[rush-path] ", why)
			assert_int(progress.level).override_failure_message(why).is_equal(int(got[2]["level"]))
			assert_int(progress.pending).override_failure_message(why).is_equal(0)
			assert_that(RushPath.counts(h, {"stacks": progress.stacks})).override_failure_message(why).is_equal(RushPath.counts(h, got[2]))
			assert_str(String(BranchLock.locked(h.upgrade_pool, progress.stacks))).override_failure_message(why).is_equal(String(br.id))
			for u in h.upgrade_pool.upgrades:  # 반대 갈래 일반 패 없음, 상한 안
				var n := int(progress.stacks.get(u.id, 0))
				assert_bool(n == 0 or u.branch == &"" or u.branch == br.id).override_failure_message(why).is_true()
				assert_int(n).override_failure_message(why).is_less_equal(BranchLock.top(h.upgrade_pool, u, progress.stacks))
			if BranchReward.count(h.upgrade_pool, br, progress.stacks) > br.reward_at:
				assert_int(int(progress.stacks.get(br.reward.id, 0))).override_failure_message(why).is_equal(1)  # 갈래 변형도 게임처럼


## 안 고르면(봇·시험) 섞어서와 같고, 섞어서는 표 그대로다.
func test_mixed_is_the_table_unchanged() -> void:
	var m := MainStub.new()
	auto_free(m)
	for way: StringName in [&"", RushPath.MIXED]:
		var got := _wear("yi_sun_sin/noryang_1598", &"")
		var p: Player = auto_free(Player.new())
		p.hero = load("res://data/heroes/yi_sun_sin.tres")
		add_child(p)
		m.build = RunBuild.new()
		m.build.begin(p, null, null)
		m.progress = RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
		BossRush.dress(m, got[2], way)
		assert_dict(m.progress.stacks).is_equal((got[0] as RunProgress).stacks)
		assert_int(m.progress.level).is_equal((got[0] as RunProgress).level)


## 손으로 켠 판(또는 HH_AP_RUSH_EXTRA)은 실제 판처럼 대장 직전 한 장이 더 있다: 갈래면 그 갈래, 섞어서면 표에 없던 패.
func test_the_extra_card_before_the_boss() -> void:
	for k: String in BossRush.table().rows:
		var h := load("res://data/heroes/%s.tres" % k.get_slice("/", 0)) as HeroData
		for way: StringName in [RushPath.MIXED, h.upgrade_pool.branches[0].id, h.upgrade_pool.branches[1].id]:
			var row: Dictionary = BossRush.table().rows[k]
			var both: Array[Dictionary] = []
			for on: bool in [false, true]:
				RushPath.extra = on
				var got := _wear(k, &"" if way == RushPath.MIXED else way)
				RushPath.wear_extra(got[0], got[1], RushPath.extra_cards(got[0], row), way)
				both.append((got[0] as RunProgress).stacks)
			RushPath.extra = false
			var added := both[1].keys().filter(func(id: Variant) -> bool: return int(both[1][id]) > int(both[0].get(id, 0)))
			var why := "%s %s 더한 패 %s" % [k, way, added]
			print("[rush-extra] ", why)
			assert_int(added.size()).override_failure_message(why).is_equal(1)
			assert_int(RushPath.counts(h, {"stacks": both[1]}).x).override_failure_message(why).is_equal(RushPath.counts(h, {"stacks": both[0]}).x + 1)
			var u := BossRush.find(h, added[0])
			assert_bool(BranchLock.blocks(h.upgrade_pool, u, both[0])).override_failure_message(why).is_false()
			if way == RushPath.MIXED:
				assert_int(int(both[0].get(u.id, 0))).override_failure_message(why).is_equal(0)


class MainStub extends Node:
	var build: RunBuild
	var progress: RunProgress


func test_ways_and_memory() -> void:
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var gw := load("res://data/heroes/gwanggaeto.tres") as HeroData
	assert_array(RushPath.ways(yi)).is_equal([&"wave", &"blade", RushPath.MIXED, RushPath.HAND])
	assert_str(RushPath.title(yi, &"wave")).is_equal("물결")
	RushPath.picked = &"wave"
	assert_str(String(RushPath.way_for(yi))).is_equal("wave")
	assert_str(String(RushPath.way_for(gw))).is_equal("")  # 다른 영웅의 갈래: 다시 묻는다
	RushPath.picked = RushPath.HAND
	assert_str(String(RushPath.way_for(gw))).is_equal("hand")


func test_buttons_only_in_the_test_build() -> void:
	var vp := Vector2(720, 1280)
	var on_path := StageSelectRush.path_rect(vp).get_center()
	BossRush.armed = true
	assert_int(StageSelectRush.what_at(on_path, vp)).is_equal(-99)  # 헤드리스 = 릴리스처럼
	HitRecordLog.force = true
	assert_int(StageSelectRush.what_at(on_path, vp)).is_equal(-7)
	assert_int(StageSelectRush.what_at(on_path, vp, false)).is_equal(-99)  # 원정 보기: 다음 영웅 단추 자리
	assert_int(StageSelectRush.what_at(StageSelectRush.rect(vp).get_center(), vp)).is_equal(-5)
	RushPath.picked = &"wave"
	StageSelectRush.press_path()
	assert_str(String(RushPath.picked)).is_equal("")
	StageSelectRush.press()  # 끔
	assert_bool(RushPath.ask).is_false()
	assert_int(StageSelectRush.what_at(on_path, vp)).is_equal(-99)
	StageSelectRush.press()
	assert_bool(RushPath.ask).is_true()


func test_bot_env_value() -> void:
	assert_str(String(RushAp.path_of("", &"yi_sun_sin"))).is_equal("")
	assert_str(String(RushAp.path_of("1", &"yi_sun_sin"))).is_equal("wave")
	assert_str(String(RushAp.path_of("2", &"gwanggaeto"))).is_equal("earth")
	assert_str(String(RushAp.path_of("blade", &"yi_sun_sin"))).is_equal("blade")


func _open_main() -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.hero_clears = {}
	GameSettings.save_settings()
	HitRecordLog.force = true
	BossRush.armed = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	return main


func _ask_of(main: Node) -> RushPathAsk:
	for c in main.get_children():
		if c is CanvasLayer and c.get_child_count() > 0 and c.get_child(0) is RushPathAsk:
			return c.get_child(0)
	return null


func test_asks_once_then_replay_goes_straight() -> void:
	LessonAsk.auto_take_all = false
	RushPath.ask = true
	var main := _open_main()
	await get_tree().process_frame
	await get_tree().process_frame
	var ask := _ask_of(main)
	assert_object(ask).is_not_null()
	assert_bool(get_tree().paused).is_true()  # 고르는 동안 대장이 나오지 않는다
	assert_str(ask.label_of(0)).is_equal("물결")
	ask.choose(0)
	assert_bool(get_tree().paused).is_false()
	assert_str(String(BranchLock.locked(main.build.hero.upgrade_pool, main.progress.stacks))).is_equal("wave")
	assert_bool(main.is_choosing()).is_false()
	remove_child(main)
	var again := _open_main()  # 다시 하기
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(_ask_of(again)).is_null()
	assert_str(String(BranchLock.locked(again.build.hero.upgrade_pool, again.progress.stacks))).is_equal("wave")


func test_by_hand_opens_the_tables_number_of_screens() -> void:
	RushPath.ask = true
	RushPath.picked = RushPath.HAND
	var main := _open_main()
	await get_tree().process_frame
	await get_tree().process_frame
	var row := BossRush.table().row(&"yi_sun_sin", main.run_config.stage.id)
	var want := RushPath.counts(main.build.hero, row)
	assert_int(main.progress.level).is_equal(int(row["level"]))
	var n := 0
	while main.is_choosing() and n < 60:
		main.seal_choice.pick(0)
		n += 1
	assert_int(n).is_equal(want.x + want.y + 1)  # 표의 장 수 + 대장 직전 한 장
	assert_int(main.progress.pending).is_equal(0)
	assert_bool(get_tree().paused).is_false()
