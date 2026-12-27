extends GdUnitTestSuite
## 진짜 판의 고르기 창 (RunOffers.offer_next): 적장 사냥은 약초로 채우지 않고 남은 장수만, 보통 전장은 빈 자리를 약초로 (메인 12-27).

const FULL := 99

var main: Node


func after_test() -> void:
	get_tree().paused = false
	GameTime.reset()
	CardFree.on = false
	SynergyState.reset()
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
	await get_tree().process_frame


## leave 패만 남긴 채 고르기 하나를 연다.
func _offer(side_mode: bool, leave: Array) -> void:
	CardFree.on = side_mode
	main.progress.stacks = {}
	for u: UpgradeDef in main.build.hero.upgrade_pool.upgrades:
		if not leave.has(u.id):
			main.progress.stacks[u.id] = FULL
	var gains: Array[int] = [1]
	main.levels.gains = gains
	main.major_pending = 0
	main.break_picks = 1
	main._offer_next()


func test_hunt_shows_only_what_is_left() -> void:
	await _open_main()
	_offer(true, [&"haeryong_wide", &"vitality"])
	assert_bool(main.is_choosing()).is_true()
	var ids: Array = main.seal_choice.choices.map(func(u: UpgradeDef) -> StringName: return u.id)
	assert_array(ids).contains_exactly_in_any_order([&"haeryong_wide", &"vitality"])


## 한 장뿐이면 곁 모드의 예전 규칙대로 창 없이 익힌다 (CardAuto), 빈 손이면 건너뛴다.
func test_hunt_takes_the_last_card_and_skips_an_empty_hand() -> void:
	await _open_main()
	_offer(true, [&"vitality"])
	assert_bool(main.is_choosing()).is_false()
	assert_int(int(main.progress.stacks.get(&"vitality", 0))).is_equal(1)
	_offer(true, [])
	assert_bool(main.is_choosing()).is_false()


func test_normal_stage_still_fills_with_herbs() -> void:
	await _open_main()
	_offer(false, [&"vitality"])
	assert_bool(main.is_choosing()).is_true()
	assert_int(main.seal_choice.choices.size()).is_equal(3)
	assert_int(main.seal_choice.choices.filter(func(u: UpgradeDef) -> bool: return u is FillerCard).size()).is_equal(2)
