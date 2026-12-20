extends GdUnitTestSuite
## 여는 영상·공통 이야기는 설치 뒤 처음 한 번 (사용자 12-07): 본 기록을 저장하고, 칸이 없는 옛 저장은 이미 본 것으로.
## 설정 "이야기 다시 보기"(이야기 줄의 작은 단추) → 확인 → 여는 영상 + 한얼 이야기를 다시. 공통 이야기 첫 화면에 "한얼 이야기".

var _saved: Array = []


func before_test() -> void:
	_saved = [GameSettings.opening_seen, GameSettings.intro_seen, GameSettings.story_replay, GameSettings.title_seen,
		GameSettings.hero_picked, GameSettings.settings_path, GameSettings.story_enabled, GameSettings.language,
		GameSettings.want_stage_list, GameSettings.stage_picked]  # 입장 뒤 켜지는 전장 목록 차례가 뒤 스위트로 새지 않게 (18.4 test_tutorial_charge_spot)
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.opening_seen = _saved[0]
	GameSettings.intro_seen = _saved[1]
	GameSettings.story_replay = _saved[2]
	GameSettings.title_seen = _saved[3]
	GameSettings.hero_picked = _saved[4]
	GameSettings.settings_path = _saved[5]
	GameSettings.story_enabled = _saved[6]
	GameSettings.language = _saved[7]
	GameSettings.want_stage_list = _saved[8]
	GameSettings.stage_picked = _saved[9]
	Loc.apply(Loc.EN if GameSettings.language == Loc.EN else Loc.KO)
	get_tree().paused = false


## 0.4.4처럼 본 기록 칸이 없는 옛 저장: 여는 영상·공통 이야기를 이미 본 것으로 (깔아 덮어도 다시 안 나옴).
func test_old_save_without_keys_counts_as_seen() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "stage_records", {})
	cfg.set_value("game", "hero_id", "gwanggaeto")
	cfg.save(GameSettings.settings_path)
	GameSettings.opening_seen = false
	GameSettings.intro_seen = false
	GameSettings.load_settings()
	assert_bool(GameSettings.opening_seen).is_true()
	assert_bool(GameSettings.intro_seen).is_true()


## 새로 깐 앱: 저장 없음 → 안 봄. 본 뒤 저장하면 다음에 켤 때(이번 실행 값이 비어도) 봄으로 읽힌다.
func test_fresh_install_sees_them_once_then_remembers() -> void:
	GameSettings.opening_seen = false
	GameSettings.intro_seen = false
	GameSettings.load_settings()
	assert_bool(GameSettings.opening_seen).is_false()
	assert_bool(GameSettings.intro_seen).is_false()
	GameSettings.save_settings()  # 언어 고르기처럼 영상 전에 저장해도
	GameSettings.load_settings()
	assert_bool(GameSettings.opening_seen).is_false()
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.save_settings()
	GameSettings.opening_seen = false  # 다음에 켬
	GameSettings.intro_seen = false
	GameSettings.load_settings()
	assert_bool(GameSettings.opening_seen).is_true()
	assert_bool(GameSettings.intro_seen).is_true()


## "이야기 다시 보기": 둘 다 안 본 것으로, 첫 화면부터, 이야기를 꺼 뒀어도 한 번.
func test_replay_clears_both_and_back_to_title() -> void:
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.replay_story()
	assert_bool(GameSettings.opening_seen).is_false()
	assert_bool(GameSettings.intro_seen).is_false()
	assert_bool(GameSettings.story_replay).is_true()
	assert_bool(GameSettings.title_seen).is_false()
	GameSettings.save_settings()
	GameSettings.load_settings()  # 다시 시작한 본 장면이 읽어도 안 본 그대로
	assert_bool(GameSettings.opening_seen).is_false()
	assert_bool(GameSettings.intro_seen).is_false()


## 이야기를 꺼 뒀어도 다시 보기 뒤 입장하면 공통 이야기가 한 번 나온다 (그다음엔 다시 안 나옴).
func test_replay_shows_the_prologue_even_with_stories_off() -> void:
	GameSettings.story_enabled = false
	GameSettings.opening_seen = true  # 영상은 test_boot·StartFlow가 본다 (여기선 입장 뒤만)
	GameSettings.intro_seen = false
	GameSettings.story_replay = true
	GameSettings.title_seen = false
	GameSettings.hero_picked = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var title: TitleScreen = main.title_screen
	title._process(0.5)
	var b := title.button_rect().get_center()
	title.handle_touch(0, b, true)
	title.handle_touch(0, b, false)
	assert_bool(main.story_intro.is_open()).is_true()
	assert_object(main.story_intro.data).is_same(load("res://data/intro/story_intro.tres"))
	assert_bool(GameSettings.story_replay).is_false()  # 한 번 쓰고 비움
	main.story_intro.finish()
	assert_bool(GameSettings.intro_seen).is_true()
	get_tree().paused = false
	main.free()


## 설정: 이야기 줄의 "다시 보기" → 확인 → 다시 보기 (나가기와 따로). 판 중이면 그 판을 그만둔다고 묻는다.
func test_settings_replay_button_confirms_then_asks_for_replay() -> void:
	var s: SettingsScreen = auto_free(SettingsScreen.new())
	s.size = Vector2(720, 1280)
	add_child(s)
	var got: Array = []
	s.exit_confirmed.connect(func(m: StringName) -> void: got.append(m))
	for mode in [&"title", &"quit"]:
		s.open()
		s.exit_mode = mode
		var r := s.replay_rect()
		assert_bool(s.row_rect(SettingsScreen.ROWS.find(&"story")).has_point(r.get_center())).is_true()  # 이야기 줄 위 (켬·끔 단추와 같은 높이)
		assert_bool(r.intersects(s.toggle_rect(SettingsScreen.ROWS.find(&"story")))).is_false()  # 켬·끔과 안 겹침
		assert_bool(r.has_point(s.row_rect(SettingsScreen.ROWS.find(&"story")).get_center())).is_false()  # 줄 가운데 누름은 켬·끔 (test_settings)
		var label_w := UiStyle.BODY_FONT.get_string_size(Loc.t("이야기"), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		assert_float(r.position.x).is_greater(s.row_rect(SettingsScreen.ROWS.find(&"story")).position.x + label_w)  # 줄 이름과 안 겹침
		var was := GameSettings.story_enabled
		s.handle_touch(0, r.get_center(), true)
		s.handle_touch(0, r.get_center(), false)
		assert_bool(GameSettings.story_enabled).is_equal(was)  # 줄 켬·끔은 그대로
		assert_bool(s.is_confirming()).is_true()
		assert_str(s._exit_text(1)).is_equal("이 전장을 그만두고" if mode == &"title" else "여는 영상과 한얼 이야기를")
		var y := s.confirm_yes_rect().get_center()
		s.handle_touch(0, y, true)
		s.handle_touch(0, y, false)
	assert_array(got).is_equal([&"replay", &"replay"])
	s.open()  # 나가기는 그대로 나가기
	s.exit_mode = &"title"
	s.handle_touch(0, s.exit_rect().get_center(), true)
	s.handle_touch(0, s.exit_rect().get_center(), false)
	s.handle_touch(0, s.confirm_yes_rect().get_center(), true)
	s.handle_touch(0, s.confirm_yes_rect().get_center(), false)
	assert_str(String(got[2])).is_equal("title")
	get_tree().paused = false


## 공통 이야기 첫 화면 제목: 한국어 "한얼 이야기", 영어 "The Tale of Haneol". 영웅 이야기에는 없음.
func test_prologue_heading_in_both_languages() -> void:
	var d: IntroData = load("res://data/intro/story_intro.tres")
	assert_str(d.heading).is_equal("한얼 이야기")
	assert_str((load("res://data/intro/story_yi_sun_sin.tres") as IntroData).heading).is_empty()
	Loc.apply(Loc.EN)
	assert_str(Loc.t(d.heading)).is_equal("The Tale of Haneol")
	assert_str(Loc.t("다시 보기")).is_equal("Replay")
