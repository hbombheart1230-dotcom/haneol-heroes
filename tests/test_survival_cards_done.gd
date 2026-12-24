extends GdUnitTestSuite
## 끝없는 싸움에서 패를 다 익힌 뒤 (메인 12-24): 빈 고르기 창이 뜨지 않고 싸움이 이어진다. 네 영웅 모두 진짜 판에서 한 장씩 끝까지 골라 본다.
## 곁들여 익힐 수 있는 패 수를 적는다 ([cards-all] 줄, 경험 몫 정할 때 본다). 경험 몫 (SurvivalData.xp_by_round)도 여기서.

const FIELD := "res://data/stages/survival_field.tres"
const MORE := 300


func after_test() -> void:
	get_tree().paused = false
	GameTime.reset()
	SideMode.stop()
	CardFree.on = false
	SurvivalSpawn.last = null
	GameSettings.stage_picked = false
	GameSettings.stage_id = &""
	GameSettings.hero_id = &"yi_sun_sin"
	SynergyState.reset()


func _open(hero: StringName) -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.hero_stages = {}
	GameSettings.hero_clears = {}
	GameSettings.stage_id = &"survival_field"
	GameSettings.stage_picked = true
	SideMode.active = SideMode.ENDLESS
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	return main


func _sum(stacks: Dictionary) -> int:
	var n := 0
	for k in stacks:
		n += int(stacks[k])
	return n


func _learn_all(hero: StringName) -> void:
	var main := _open(hero)
	await get_tree().process_frame
	assert_bool(SurvivalSpawn.on(main)).override_failure_message("끝없는 싸움 판이 열려야 한다").is_true()
	assert_bool(main.state.is_playing()).is_true()
	var last := -1
	for i in MORE:
		main.progress.pending = maxi(main.progress.pending, 1)
		main._offer_next()
		if main.is_choosing():
			assert_int(main.seal_choice.choices.size()).override_failure_message("%s: 빈 고르기 창" % hero).is_greater(0)
			main.seal_choice.pick(0)
		var n := _sum(main.progress.stacks)
		if n == last and not main.is_choosing():
			break
		last = n
	print("[cards-all] %s %d장" % [hero, last])
	assert_int(last).is_between(20, MORE - 1)
	for i in 3:  # 다 익힌 뒤 경지가 더 올라도 창 없이, 적립도 쌓이지 않고, 판은 계속
		main.progress.add_xp(main.progress.xp_to_next())
		main._offer_next()
		assert_bool(main.is_choosing()).override_failure_message("%s: 다 익혔는데 창이 떴다" % hero).is_false()
		assert_int(main.progress.pending).is_equal(0)
	assert_bool(get_tree().paused).is_false()
	assert_bool(main.state.is_playing()).is_true()
	assert_float(main.spawner.survival.cards_done_at).is_greater_equal(0.0)
	var t0: float = main.state.elapsed
	for i in 20:
		await get_tree().physics_frame
	assert_float(main.state.elapsed).override_failure_message("%s: 싸움이 멈췄다" % hero).is_greater(t0)


func test_yi_sun_sin_goes_on_without_cards() -> void:
	await _learn_all(&"yi_sun_sin")


func test_gwanggaeto_goes_on_without_cards() -> void:
	await _learn_all(&"gwanggaeto")


func test_sejong_goes_on_without_cards() -> void:
	await _learn_all(&"sejong")


func test_shin_saimdang_goes_on_without_cards() -> void:
	await _learn_all(&"shin_saimdang")


## 벌판의 경험 몫: 첫 세 바퀴는 다 받고, 그 뒤로는 줄기만 하며 0이 되지 않는다.
func test_field_xp_share_only_goes_down() -> void:
	var d: SurvivalData = (load(FIELD) as StageTheme).survival
	for k in 3:
		assert_float(d.xp_at(k)).is_equal(1.0)
	for k in range(3, 12):
		assert_float(d.xp_at(k)).is_between(0.1, d.xp_at(k - 1))
	assert_float(d.xp_at(3)).is_less(1.0)
	assert_float(d.xp_at(7)).is_less(d.xp_at(3))


## 바퀴마다 경험 몫: 비면 그대로, 표가 끝나면 마지막 값. 소수는 버리지 않고 쌓는다.
func test_xp_share_by_round_keeps_fractions() -> void:
	var d := SurvivalData.new()
	assert_float(d.xp_at(7)).is_equal(1.0)
	d.xp_by_round = PackedFloat32Array([1.0, 0.5])
	assert_float(d.xp_at(-1)).is_equal(1.0)
	assert_float(d.xp_at(9)).is_equal(0.5)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.survival_data = d
	sp.survival = SurvivalQueue.new()
	sp.survival.at_round = 3
	assert_float(sp.xp_mult()).is_equal(0.5)
	var p := RunProgress.new()
	var feed := ScoreFeed.new(p, null)
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.xp = 1
	for i in 10:
		feed.kill(e, 0.5)
	assert_int(p.total).is_equal(5)
