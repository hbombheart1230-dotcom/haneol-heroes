extends GdUnitTestSuite
## 대장이 살아 있는 동안 패 고르는 창이 안 뜬다 (BossNoCards, 사용자 12-23 "흐름이 끊겨"): 단계 넘김·정예 처치·경지 오름 어느 길로도.
## 끝나는 판의 정예 몫은 작은 보상, 적장 사냥은 쌓아 두었다가 뒤에. 대장 직전엔 boss_extra_cards장을 더.

var main: Node
var _records := {}


func before_test() -> void:
	var gs: Script = GameSettings
	for k in WinHold.KEYS:  # 대장이 쓰러지는 순간 이김이 적힌다
		var v: Variant = gs.get(k)
		_records[k] = v.duplicate(true) if v is Dictionary else v


func after_test() -> void:
	var gs: Script = GameSettings
	for k: StringName in _records:
		gs.set(k, _records[k])
	FoeHunt.stop()
	get_tree().paused = false
	GameTime.reset()
	GameSettings.hero_clears = {}
	GameSettings.hero_stages = {}


func _open_main() -> void:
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
	main = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))


func _boss() -> Enemy:
	main.spawner.waves.jump_to_boss()
	main.spawner.waves.phase = WaveRunner.Phase.BOSS
	return main.spawner.spawn_boss()


func test_no_card_screen_while_the_boss_lives() -> void:
	_open_main()
	await get_tree().process_frame
	assert_bool(BossNoCards.fighting(main)).is_false()
	var b := _boss()
	assert_bool(BossNoCards.fighting(main)).is_true()
	main.progress.pending = 3
	main.break_picks = 2
	main._on_breather(false)  # 단계 넘김
	assert_bool(main.is_choosing()).is_false()
	assert_int(main.progress.pending).is_equal(0)  # 고를 자리가 없는 몫이 패 수에 남지 않는다
	main.break_picks = 2
	main._offer_next()  # 다른 길로 불려도
	assert_bool(main.is_choosing()).is_false()
	assert_bool(get_tree().paused).is_false()
	b.health.kill()
	assert_bool(BossNoCards.fighting(main)).is_false()


func test_phase_breather_still_refills_the_guard() -> void:
	_open_main()
	await get_tree().process_frame
	_boss()
	var g := main.player.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard
	if g == null:
		g = PlayerGuard.attach(main.player)
	g.bonus = 2  # 덧막기는 숨 고르기에 사라진다 = refill이 불렸다
	main._on_breather(false)
	assert_int(g.bonus).is_equal(0)


func test_elite_in_the_boss_fight_gives_a_dash_instead_of_a_card() -> void:
	_open_main()
	await get_tree().process_frame
	_boss()
	var p: Player = main.player
	p.dash.charges = 0
	var e: Enemy = main.spawner.spawn_elite()
	e.health.kill()
	assert_int(main.major_pending).is_equal(0)
	assert_int(p.dash.charges).is_equal(1)
	assert_bool(main.is_choosing()).is_false()
	p.dash.charges = p.dash.max_charges  # 받을 것이 없으면 글도 없다
	assert_str(BossNoCards.reward(main)).is_equal("")
	p.dash.charges = 0
	assert_str(BossNoCards.reward(main)).is_equal(Loc.t(BossNoCards.DASH_TEXT))


func test_hunt_keeps_the_share_for_after_the_boss() -> void:
	_open_main()
	await get_tree().process_frame
	_boss()
	FoeHunt._active = true
	var run := FoeHuntRun.new()
	run.name = FoeHuntRun.NODE_NAME
	run.main = main
	run.set_physics_process(false)
	main.add_child(run)
	assert_bool(FoeHunt.next_locked()).is_false()  # 시험은 전체판 규칙이 꺼져 있다
	assert_bool(BossNoCards.goes_on(main)).is_true()
	main.spawner.spawn_elite().health.kill()
	assert_int(main.major_pending).is_equal(1)
	main.progress.pending = 0
	main._on_breather(false)
	assert_int(main.progress.pending).is_equal(1)  # 오른 경지가 없어도 숨 고르기 최소 한 장
	main._on_breather(false)
	assert_int(main.progress.pending).is_equal(2)
	main.progress.pending += 2  # 경지가 둘 올랐다: 그것이 이번 몫
	main._on_breather(false)
	assert_int(main.progress.pending).is_equal(4)
	assert_bool(main.is_choosing()).is_false()


func test_extra_card_only_in_the_last_breather() -> void:
	var r := LevelRules.new()
	r.boss_extra_cards = 0
	assert_array(r.plan(0, true)).is_equal([1])
	r.boss_extra_cards = 2
	assert_array(r.plan(0, true)).is_equal([1, 1, 1])
	assert_array(r.plan(2, true)).is_equal([2, 1, 1])
	assert_array(r.plan(2, false)).is_equal([1, 1])
	assert_int(FoeHuntRun.levels_for(r, FoeHunt.data(), true).boss_extra_cards).is_equal(0)  # 사냥은 뒤에 고른다
