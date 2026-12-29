extends GdUnitTestSuite
## 설정 화면: 효과음·음악 크기(버스), 타격 진동, 이야기 켬/끔, 스킬 단추, 저장, 톱니 단추.

var screen: SettingsScreen


## 영웅 순서 열기(HeroUnlock)는 이 스위트의 대상이 아니다: 다 연 상태에서 본다.
## 빈 설정 파일을 읽는 시험이 heroes_all_open을 꺼 두고, 앞 스위트가 남긴 이긴 기록이 있으면
## 영웅 고르기가 열림 연출을 하느라 카드를 안 받는다.
func _open_all_heroes() -> void:
	GameSettings.heroes_all_open = true
	GameSettings.hero_unlock_seen = PackedStringArray()
	GameSettings.hero_unlock_pending = ""


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	_open_all_heroes()
	GameSettings.tutorial_seen_heroes = PackedStringArray()  # 앞 시험이 남긴 '조작 안내 봤음'(#227)이 있으면 안내 줄이 꺼진 것으로 보여 뒤집기 기대가 어긋난다
	screen = auto_free(SettingsScreen.new())
	screen.size = Vector2(720, 1280)
	add_child(screen)


func after_test() -> void:
	GameSettings.want_stage_list = false
	get_tree().paused = false
	GameSettings.sfx_volume = 0.8
	GameSettings.music_volume = 0.8
	GameSettings.haptics_enabled = true
	GameSettings.story_enabled = true
	GameSettings.enemy_hp_bars = true
	GameSettings.show_stats = true
	GameSettings.tutorial_enabled = true
	GameSettings.tips_enabled = true
	_open_all_heroes()
	GameSettings.apply_audio()
	GameSettings.save_settings()


func _tap(pos: Vector2) -> void:
	screen.handle_touch(0, pos, true)
	screen.handle_touch(0, pos, false)


func test_bus_layout_has_music_and_sfx() -> void:
	assert_int(AudioServer.get_bus_index(&"Music")).is_greater(0)
	assert_int(AudioServer.get_bus_index(&"SFX")).is_greater(0)


func test_sliders_set_bus_volume_and_zero_mutes() -> void:
	screen.open()
	var i := SettingsScreen.ROWS.find(&"music")
	var s := screen.slider_rect(i)
	screen.handle_touch(0, Vector2(s.position.x + s.size.x * 0.5, s.get_center().y), true)
	screen.handle_drag(0, Vector2(s.position.x - 50, s.get_center().y))
	screen.handle_touch(0, Vector2(s.position.x - 50, s.get_center().y), false)
	assert_float(GameSettings.music_volume).is_equal(0.0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music"))).is_true()
	assert_bool(screen.is_open()).is_true()  # 밀대를 끌다 놓아도 닫히지 않는다
	var j := SettingsScreen.ROWS.find(&"sfx")
	var t := screen.slider_rect(j)
	_tap(Vector2(t.position.x + t.size.x * 0.5, t.get_center().y))
	assert_float(GameSettings.sfx_volume).is_equal_approx(0.5, 0.001)
	var bus := AudioServer.get_bus_index(&"SFX")
	assert_bool(AudioServer.is_bus_mute(bus)).is_false()
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(linear_to_db(0.5), 0.01)


## 낮은 화면(줄이 좁음): 노랫소리 단추 윗부분은 음량을 안 건드리고, 효과음 손잡이 아랫부분은 음악을 안 건드린다.
func test_slider_touch_stays_in_its_row() -> void:
	screen.size = Vector2(720, 1280)
	screen.open()
	GameSettings.music_volume = 0.8
	GameSettings.sfx_volume = 0.8
	var vocals := screen.toggle_rect(SettingsScreen.ROWS.find(&"vocals"))
	var on := bool(screen.value_of(&"vocals"))
	_tap(Vector2(vocals.get_center().x, vocals.position.y + 1.0))
	assert_bool(bool(screen.value_of(&"vocals"))).is_not_equal(on)
	assert_float(GameSettings.music_volume).is_equal_approx(0.8, 0.001)
	var i := SettingsScreen.ROWS.find(&"sfx")
	var s := screen.slider_rect(i)
	_tap(Vector2(s.position.x + s.size.x * 0.5, screen.row_rect(i).end.y - 1.0))
	assert_float(GameSettings.sfx_volume).is_equal_approx(0.5, 0.001)
	assert_float(GameSettings.music_volume).is_equal_approx(0.8, 0.001)


## 큰 기술 단추는 없앴다 (사용자 12-29): 줄이 없고, 남은 줄이 빈 자리 없이 같은 사이로 이어진다.
func test_no_skill_button_row_and_no_gap() -> void:
	assert_bool(SettingsScreen.ALL_ROWS.has(&"skill_button")).is_false()
	assert_bool(SettingsScreen.LABELS.values().has("기술 단추")).is_false()
	for i in range(1, SettingsScreen.ROWS.size()):
		assert_float(screen.row_rect(i).position.y - screen.row_rect(i - 1).end.y).is_equal_approx(6.0, 0.01)


func test_toggles_flip_and_persist() -> void:
	screen.open()
	GameSettings.tutorial_enabled = true
	for row in [&"haptics", &"story", &"enemy_hp", &"stats", &"tutorial"]:
		var before := bool(screen.value_of(row))
		_tap(screen.row_rect(SettingsScreen.ROWS.find(row)).get_center())
		assert_bool(bool(screen.value_of(row))).is_equal(not before)
	GameSettings.haptics_enabled = true
	GameSettings.story_enabled = true
	GameSettings.load_settings()  # 저장된 값으로 되돌아간다
	assert_bool(GameSettings.haptics_enabled).is_false()
	assert_bool(GameSettings.story_enabled).is_false()
	assert_bool(GameSettings.enemy_hp_bars).is_false()
	assert_bool(GameSettings.show_stats).is_false()
	assert_bool(GameSettings.tutorial_enabled).is_false()  # 조작 안내 끔이 저장됨


func test_dev_stats_start_off_and_ignore_old_key() -> void:
	# 화면 아래 "대시 미달…" 같은 개발용 글자는 처음엔 끔. 예전 키(처음 값 켬)로 저장된 폰도 꺼진 채로.
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "stage_records", {})
	cfg.set_value("display", "show_stats", true)
	cfg.save(GameSettings.settings_path)
	GameSettings.show_stats = true
	GameSettings.load_settings()
	assert_bool(GameSettings.show_stats).is_false()


func test_tutorial_setting_starts_on_and_turning_on_shows_it_again() -> void:
	var fresh := ConfigFile.new()  # 저장 파일에 값이 없으면 (처음 설치) 켬
	fresh.save(GameSettings.settings_path)
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = false
	GameSettings.coach_seen = true  # 조작 안내 화면이 시험 입력을 막지 않게
	GameSettings.load_settings()
	assert_bool(GameSettings.tutorial_enabled).is_true()
	assert_bool(bool(screen.value_of(&"tutorial"))).is_true()
	screen.set_value(&"tutorial", false)
	GameSettings.tutorial_done = true  # 이번 실행에서 이미 봄
	screen.set_value(&"tutorial", true)
	assert_bool(GameSettings.tutorial_done).is_false()  # 다시 켜면 다음 판에 나온다


func test_haptics_respects_setting() -> void:
	GameSettings.haptics_enabled = false
	assert_bool(Haptics.pulse(30)).is_false()
	GameSettings.haptics_enabled = true
	assert_bool(Haptics.pulse(30, 0.4)).is_true()
	assert_array(Haptics.last).is_equal([30, 0.4])


func test_open_pauses_and_close_restores() -> void:
	get_tree().paused = false
	screen.open()
	assert_bool(get_tree().paused).is_true()
	_tap(screen.close_rect().get_center())
	assert_bool(screen.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	get_tree().paused = true
	screen.open()
	_tap(Vector2(5, 5))  # 판 밖을 눌러도 닫힘, 원래 멈춤 상태 유지
	assert_bool(screen.is_open()).is_false()
	assert_bool(get_tree().paused).is_true()


func test_gear_button_opens_screen() -> void:
	var gear: SettingsButton = auto_free(SettingsButton.new())
	gear.size = Vector2(720, 1280)
	gear.screen = screen
	add_child(gear)
	assert_bool(gear.handle_touch(0, Vector2(100, 600), true)).is_false()  # 다른 곳은 넘긴다
	var c := gear.center()
	assert_bool(gear.handle_touch(0, c, true)).is_true()
	assert_bool(gear.handle_touch(0, c, false)).is_true()
	assert_bool(screen.is_open()).is_true()


func test_story_off_skips_prologue_and_hero_story() -> void:
	GameSettings.tutorial_seen_heroes = PackedStringArray(["yi_sun_sin"])  # 조작 안내를 본 사람 (맨 처음 싸움은 목록 없이: test_first_ten)
	GameSettings.story_enabled = false
	GameSettings.title_seen = false
	GameSettings.opening_seen = true
	GameSettings.hero_picked = false
	GameSettings.hero_id = &""  # 마지막 영웅 없음 → 영웅 고르기
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var title: TitleScreen = main.title_screen
	title._process(0.5)
	var b := title.button_rect().get_center()
	title.handle_touch(0, b, true)
	title.handle_touch(0, b, false)
	assert_bool(main.story_intro.is_open()).is_false()
	var sel: HeroSelect = main.hero_select
	var c := sel.slot_rect(0).get_center()
	sel.handle_touch(0, c, true)
	sel.handle_touch(0, c, false)
	assert_bool(main.story_intro.is_open()).is_false()
	assert_bool(main.stage_select.is_open()).is_true()  # 이야기 없이 바로 전장 목록
	main.stage_select.press(0)
	assert_bool(main.waiting_pick).is_false()
	get_tree().paused = false
	main.queue_free()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"


func test_panel_fits_screen_with_all_rows() -> void:
	screen.open()
	var vp := Rect2(Vector2.ZERO, screen.size)
	assert_bool(vp.encloses(screen.panel_rect())).is_true()
	assert_bool(screen.panel_rect().encloses(screen.close_rect())).is_true()
	assert_float(screen.row_rect(SettingsScreen.ROWS.size() - 1).end.y).is_less_equal(screen.close_rect().position.y)


func test_enemy_bars_only_for_hurt_non_boss_when_enabled() -> void:
	var bars: EnemyBars = auto_free(EnemyBars.new())
	add_child(bars)
	var scene := preload("res://scenes/enemy.tscn")
	var hurt: Enemy = scene.instantiate()
	hurt.data = preload("res://data/enemies/chaser.tres")
	add_child(auto_free(hurt))
	hurt.set_physics_process(false)
	var full: Enemy = scene.instantiate()
	full.data = preload("res://data/enemies/chaser.tres")
	add_child(auto_free(full))
	full.set_physics_process(false)
	var boss: Enemy = scene.instantiate()
	boss.data = preload("res://data/enemies/boss_general.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	hurt.health.damage(1)
	boss.health.damage(1)
	GameSettings.enemy_hp_bars = true
	assert_int(bars.bars().size()).is_equal(1)
	assert_float(bars.bars()[0][1]).is_less(1.0)
	GameSettings.enemy_hp_bars = false
	assert_int(bars.bars().size()).is_equal(0)


func test_tips_row_toggles_and_persists() -> void:
	screen.open()
	GameSettings.tips_enabled = true
	assert_bool(bool(screen.value_of(&"tips"))).is_true()
	_tap(screen.row_rect(SettingsScreen.ROWS.find(&"tips")).get_center())
	assert_bool(GameSettings.tips_enabled).is_false()  # 처음 만나면 알림 끔
	GameSettings.tips_enabled = true
	GameSettings.load_settings()
	assert_bool(GameSettings.tips_enabled).is_false()  # 저장됨
	_tap(screen.row_rect(SettingsScreen.ROWS.find(&"tips")).get_center())
	assert_bool(GameSettings.tips_enabled).is_true()
	assert_str(SettingsScreen.LABELS[&"tips"]).is_equal("처음 만나면 알림")
