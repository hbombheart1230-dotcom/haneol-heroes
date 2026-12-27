extends GdUnitTestSuite
## 다 찬 기술의 변형 손이 판에서 뜨는 흐름 (32, 사용자 12-27 "6번째 자동 변형은 빼자"): 저절로 붙는 것 없이, 몫이 0이어도 바로 다음에 한 번.
## 합친 손(두 장·세 장 몫)에서 한 칸만 차는 패를 고르면 남은 몫이 다음 손으로 돌아온다 (12-27).

var main: Node


func after_test() -> void:
	CardFree.on = false
	FoeHunt.stop()
	get_tree().paused = false
	GameTime.reset()
	SynergyState.reset()
	SkillGrowthData.mode = -1
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.hero_clears = {}
	GameSettings.hero_stages = {}


func _open(hero: StringName = &"yi_sun_sin") -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = false
	GameSettings.hero_stages = {}
	GameSettings.hero_clears = {}
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	await get_tree().process_frame


func _card(slot: StringName, row: StringName) -> UpgradeDef:
	return main.build.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0]


## 손을 거치지 않고 입힌다 (앞 물결들에서 고른 셈).
func _wear(slot: StringName, wide: int, many: int) -> void:
	for row: Array in [[&"wide", wide], [&"many", many]]:
		var u := _card(slot, row[0])
		for i in int(row[1]):
			main.build.apply(u)
			main.progress.stacks[u.id] = int(main.progress.stacks.get(u.id, 0)) + 1


## 남은 고르기를 정하고 그 첫 손에서 u를 고른다.
func _choose(u: UpgradeDef, gains: Array[int]) -> void:
	main.levels.gains = gains
	main.break_picks = gains.size()
	RunOffers.on_upgrade_chosen(main, u, false)


## 열린 손에서 고른다 (이름이 써지는 연출은 건너뛴다).
func _take(u: UpgradeDef) -> void:
	main.seal_choice._take(u)


func _hand() -> Array[UpgradeDef]:
	return main.seal_choice.choices


func _is_forms(slot: StringName) -> bool:
	var h := _hand()
	return h.size() >= 2 and h[0].side == &"sweep" and h[1].side == &"focus" and h[0].form_of == slot and h[1].form_of == slot


func test_the_last_card_opens_the_forms_with_no_picks_left() -> void:
	for hero: StringName in [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]:
		await _open(hero)
		var full := SkillRows.full()
		_wear(&"tap", full, full - 1)
		_choose(_card(&"tap", &"many"), [1])
		assert_int(main.break_picks).is_equal(0)
		assert_bool(main.is_choosing()).override_failure_message(String(hero)).is_true()
		assert_bool(_is_forms(&"tap")).is_true()
		assert_int(_hand().size()).is_equal(3)
		assert_str(String(_hand()[2].side)).is_equal("")
		assert_int(main.build.picked.keys().filter(func(id: StringName) -> bool: return main.build.hero.major_pool.upgrades.any(func(u: UpgradeDef) -> bool: return u.id == id)).size()).is_equal(0)  # 아무 변형도 안 붙었다
		var u := _hand()[1]
		var pending: int = main.progress.pending
		_take(u)
		assert_int(int(main.progress.stacks.get(u.id, 0))).is_equal(1)
		assert_int(main.progress.pending).is_equal(pending)
		assert_bool(main.is_choosing()).is_false()
		assert_str(String(FormSides.owed(main.build))).is_equal("")
		main.queue_free()
		await get_tree().process_frame


## 평소 패를 고르면 두 번 더 (모두 세 번), 그 두 번은 평소 몫을 쓴다.
func test_a_plain_pick_brings_the_forms_twice_more_on_usual_shares() -> void:
	await _open()
	_wear(&"tap", 3, 2)
	_choose(_card(&"tap", &"many"), [1])
	_take(_card(&"dash", &"wide"))  # 몫 없는 손
	assert_bool(main.is_choosing()).is_false()  # 몫이 없으니 저절로 또 열리지 않는다
	main.levels.gains = [1, 1, 1] as Array[int]
	main.break_picks = 3
	main._offer_next()
	for left in [2, 1]:
		assert_bool(_is_forms(&"tap")).is_true()
		_take(_card(&"counter", &"wide"))
		assert_int(main.break_picks).is_equal(left)
	assert_bool(main.is_choosing()).is_true()
	assert_str(String(_hand()[0].side)).is_equal("")  # 세 번 뒤엔 그만


## 대장 직전 마지막 손에서 다 차도 대장이 나오기 전에 열린다. 싸우는 중이면 미뤘다가 연다.
func test_before_the_boss_and_put_off_during_the_boss() -> void:
	await _open()
	main.spawner.waves.jump_to_boss()
	_wear(&"tap", 3, 2)
	_choose(_card(&"tap", &"many"), [1])
	assert_bool(_is_forms(&"tap")).is_true()
	_take(_hand()[0])
	assert_bool(main.is_choosing()).is_false()
	main.spawner.waves.phase = WaveRunner.Phase.BOSS
	var b: Enemy = main.spawner.spawn_boss()
	assert_bool(BossNoCards.fighting(main)).is_true()
	_wear(&"dash", 3, 3)
	main._offer_next()
	assert_bool(main.is_choosing()).is_false()
	b.remove_from_group(Enemy.BOSS_GROUP)
	main.spawner.remove_child(b)  # 대장이 없어진 뒤 (이김 연출 없이)
	b.queue_free()
	assert_bool(BossNoCards.fighting(main)).is_false()
	main._offer_next()
	assert_bool(_is_forms(&"dash")).is_true()


## 한 번에 두 칸: 둘 다 차며 끝나도, 한 칸이 남아 끝나도 변형 손이 먼저 열리고 남은 몫은 그다음 손으로.
func test_a_double_pick_that_fills_the_skill() -> void:
	await _open()
	_wear(&"tap", 3, 1)
	_choose(_card(&"tap", &"many"), [2])
	assert_int(int(main.progress.stacks[_card(&"tap", &"many").id])).is_equal(3)
	assert_bool(_is_forms(&"tap")).is_true()
	assert_int(main.break_picks).is_equal(0)
	_take(_hand()[0])
	assert_bool(main.is_choosing()).is_false()
	_wear(&"dash", 2, 3)
	_choose(_card(&"dash", &"wide"), [2])
	assert_bool(_is_forms(&"dash")).is_true()
	assert_int(main.break_picks).is_equal(1)  # 못 켠 한 칸
	_take(_hand()[0])
	assert_bool(main.is_choosing()).is_true()
	assert_str(String(_hand()[0].side)).is_equal("")
	assert_int(main.pick_gain(false)).is_equal(1)
	_take(_hand()[0] if _hand()[0].pair.is_empty() else _hand()[1])
	assert_bool(main.is_choosing()).is_false()


## 두 기술이 잇달아: 아직 안 뜬 쪽이 먼저, 저마다 한 번은 몫 없이.
func test_two_skills_in_a_row_each_get_their_hand() -> void:
	await _open()
	_wear(&"tap", 3, 2)
	_wear(&"dash", 3, 2)
	_choose(_card(&"tap", &"many"), [1, 1])
	assert_bool(_is_forms(&"tap")).is_true()
	_take(_card(&"dash", &"many"))  # 변형 대신 고른 평소 패가 다른 기술을 다 채운다
	assert_bool(_is_forms(&"dash")).is_true()
	assert_int(main.break_picks).is_equal(1)
	_take(_hand()[0])
	assert_bool(_is_forms(&"tap")).is_true()  # 남은 평소 몫 하나로 둘째 번
	assert_int(main.break_picks).is_equal(1)
	_take(_hand()[1])
	assert_int(main.break_picks).is_equal(0)
	assert_bool(main.is_choosing()).is_false()


## 정예 몫이 기다려도 변형 손이 먼저이고 그 몫은 그대로 남는다.
func test_elite_share_waits_behind_the_forms() -> void:
	await _open()
	_wear(&"tap", 3, 2)
	main.major_pending = 1
	main.levels.gains = [1] as Array[int]
	main.break_picks = 2
	RunOffers.on_upgrade_chosen(main, _card(&"tap", &"many"), false)
	assert_bool(_is_forms(&"tap")).is_true()
	assert_int(main.major_pending).is_equal(1)
	_take(_hand()[0])
	assert_bool(main.is_choosing()).is_true()
	assert_int(main.break_picks).is_equal(1)
	_take(_hand()[0] if _hand()[0].pair.is_empty() else _hand()[1])
	assert_bool(main.is_choosing()).is_false()
	assert_int(main.major_pending).is_equal(0)


## 적장 사냥·끝없는 싸움: 평소 패가 바닥나 창 없이 이어지는 길에서도 변형 두 장은 뜬다. 고른 뒤엔 창 없이 이어진다.
func test_forms_still_open_when_every_card_is_learned() -> void:
	await _open()
	CardFree.on = true
	var full := SkillRows.full()
	_wear(&"tap", full, full)
	for u: UpgradeDef in main.build.hero.upgrade_pool.upgrades:
		main.progress.stacks[u.id] = 99
	main.break_picks = 0
	main._offer_next()
	assert_int(_hand().size()).is_equal(2)
	assert_bool(_is_forms(&"tap")).is_true()
	_take(_hand()[0])
	main.break_picks = 1
	main._offer_next()
	assert_bool(main.is_choosing()).is_false()


## 다음 전장으로: 고른 변형은 그대로 다시 입고, 미룬 변형은 그대로 기다리되 몫 없는 손이 또 열리지 않는다.
func test_hunt_carry_keeps_the_choice_and_the_count() -> void:
	await _open(&"gwanggaeto")
	_wear(&"tap", 3, 3)
	_wear(&"dash", 3, 3)
	main._offer_next()
	var form := _hand()[1]
	_take(form)
	_take(_card(&"counter", &"wide"))
	var had: Dictionary = main.build.picked.duplicate()
	var rock: float = main.build.hero.kit.tap.rock_ratio
	assert_float(rock).is_greater(0.0)
	assert_float(main.build.hero.kit.tap.aftershock_delay).is_greater(0.0)  # 완성도 변형과 함께
	var c := FoeHuntCarry.take(main, 0)
	main.queue_free()
	await get_tree().process_frame
	await _open(&"gwanggaeto")
	FoeHuntCarry.give(main, c)
	assert_dict(main.build.picked).is_equal(had)
	assert_float(main.build.hero.kit.tap.rock_ratio).is_equal(rock)
	assert_array(main.build.pending_forms).is_equal([&"dash"])
	assert_str(String(FormSides.owed(main.build))).is_equal("")
	main.break_picks = 0
	main._offer_next()
	assert_bool(main.is_choosing()).is_false()
	main.break_picks = 1
	main._offer_next()
	assert_bool(_is_forms(&"dash")).is_true()  # 둘째 번은 평소 몫으로


## 대장 바로: 표의 패로 다 찬 기술의 변형을 싸움 전에 고른다.
func test_boss_rush_asks_for_the_forms_first() -> void:
	await _open()
	BossRush._offer_forms(main)
	assert_bool(main.is_choosing()).is_false()  # 다 찬 기술이 없으면 아무것도 안 뜬다
	main.break_picks = 0
	BossRush.dress(main, {"level": 3, "stacks": {String(_card(&"tap", &"wide").id): 3, String(_card(&"tap", &"many").id): 3}}, RushPath.MIXED)
	await get_tree().process_frame
	assert_bool(_is_forms(&"tap")).is_true()


## 합친 손에서 한 칸만 차는 패 (채움 패·짝패): 남은 몫이 바로 다음 손으로 돌아오고, 몫만큼에서 끝난다.
func test_a_one_step_card_gives_the_rest_back() -> void:
	await _open()
	var filler: UpgradeDef = FillerCards.get_default().cards[0]
	_choose(filler, [3, 1])
	for want in [2, 1]:
		assert_bool(main.is_choosing()).is_true()
		assert_int(main.pick_gain(false)).is_equal(want)  # 남은 몫이 뒤의 손보다 먼저
		assert_int(main.break_picks).is_equal(2)
		_take(filler)
	assert_int(main.break_picks).is_equal(1)
	_take(filler)
	assert_bool(main.is_choosing()).is_false()
	assert_array(main.levels.gains).is_empty()
	var pair: UpgradeDef = main.build.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.pair.size() == 2)[0]
	_choose(pair, [2])
	assert_int(int(main.progress.stacks[pair.id])).is_equal(1)
	assert_int(main.pick_gain(false)).is_equal(1)
	_take(_card(&"counter", &"wide"))
	assert_bool(main.is_choosing()).is_false()
