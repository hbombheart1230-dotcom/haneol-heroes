extends GdUnitTestSuite
## 폴드 7 화면 확인에서 걸린 둘 (모든 폰): 판이 끝나면 '적장 격파' 띠가 결과 판 위에 남지 않고,
## 우두머리 체력 띠 오른끝은 톱니(설정) 단추 그림 왼끝보다 안쪽에서 끝난다.


var _old := []


func before_test() -> void:
	_old = [GameSettings.hero_cleared.duplicate(true), GameSettings.level_cleared.duplicate(true),
		GameSettings.cleared_stages.duplicate(), GameSettings.hero_clears.duplicate(true)]


func after_test() -> void:
	# 순신으로 이긴 판(RunEnd)이 깬 기록을 남기면 뒤 스위트에서 어려움이 열려 보인다 (18.3 전체 시험 test_difficulty_pick·test_full_unlock)
	GameSettings.hero_cleared = _old[0]
	GameSettings.level_cleared = _old[1]
	GameSettings.cleared_stages = _old[2]
	GameSettings.hero_clears = _old[3]
	GameSettings.lesson_heroes = PackedStringArray()  # 판을 끝낸 시험이 '지난 판의 가르침' 표시를 다음 시험에 남기지 않게
	GameSettings.save_settings(GameSettings.test_path())  # 시험 설정 파일에도 (main.tscn이 열 때 파일에서 다시 읽는다)
	get_tree().paused = false


func test_dismiss_clears_banner_and_red() -> void:
	var b: BossBanner = auto_free(BossBanner.new())
	add_child(b)
	b._t = 0.5
	b._len = 3.0
	b.mood = 0.8
	assert_bool(b.banner_visible()).is_true()
	b.dismiss()
	assert_bool(b.banner_visible()).is_false()
	assert_float(b.mood).is_equal(0.0)


func test_run_end_dismisses_defeat_banner() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var banner := main.get_node("HUD/BossBanner") as BossBanner
	banner.defeated = true
	banner._t = 0.2  # 처치 띠가 막 떴다
	banner._len = 3.0
	assert_bool(banner.banner_visible()).is_true()
	var foe: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	foe.data = load("res://data/enemies/waegun_captain.tres")
	add_child(foe)
	foe.set_physics_process(false)
	BigBeatCueView.show_for(foe, 5.0, "떨어지는 자리에서")  # 필살 답 안내 글과 가장자리 물듦도 떠 있다 (12-28)
	HurtVignette.spread_all(get_tree(), 1.0, 1.0)
	var edge := get_tree().get_first_node_in_group(HurtVignette.GROUP) as HurtVignette
	edge.step(0.5)
	assert_float(edge.strength()).is_greater(0.0)
	assert_object(BigBeatCueView.of(foe)).is_not_null()
	main._on_ended(GameState.Result.VICTORY)
	assert_object(BigBeatCueView.of(foe)).is_null()
	assert_float(edge.strength()).is_equal(0.0)
	assert_bool(get_tree().paused).is_true()  # 판 끝엔 멈춘다 (그래서 띠 시계가 안 흐르던 것)
	assert_bool(banner.banner_visible()).is_false()
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_boss_bar_ends_left_of_gear() -> void:
	var hud := Hud.new()
	var gear := SettingsButton.new()
	auto_free(hud)
	auto_free(gear)
	for w in [720.0, 1154.0]:  # 보통 폰·S20·폴드 바깥 / 폴드 안쪽
		gear.size = Vector2(w, 1280)
		var r := BossBarDrawer.bar_rect(w, BossBarDrawer.TOP_FREE.y, BossBarDrawer.TOP_FREE.x, hud.boss_bar_right)
		var gear_left := gear.center().x - gear.radius * 1.25  # 톱니 그림 반 폭 (radius × 2.5 / 2)
		var ink_end := BossBarDrawer.drawn_right(r)  # 밑칠 번짐까지 (막대 끝 + 9 × 2.5)
		assert_float(ink_end).override_failure_message("폭 %d: 띠 그림 끝 %.0f, 톱니 왼끝 %.0f" % [w, ink_end, gear_left]).is_less_equal(gear_left)
