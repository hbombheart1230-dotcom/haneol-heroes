extends GdUnitTestSuite
## 화면 글 언어 (Loc, LanguagePick, 설정 "언어" 줄, data/i18n/en/*.po).
## 한국어 화면은 번역을 거치지 않아 원문과 한 글자도 다르지 않아야 한다. 영어는 번역 파일의 글이 나온다.

const PLACEHOLDER := "%[-0-9.]*[dsf%]"

var _path := ""
const CTX := "\u0004"  # gettext가 자리와 원문 사이에 넣는 글자 (엔진 get_message_list)


func before_test() -> void:
	_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()


func after_test() -> void:
	Loc.apply(Loc.KO)  # 다른 시험에 영어가 새지 않게
	GameSettings.language = ""
	GameSettings.remove_save_files()
	GameSettings.settings_path = _path


func _translations() -> Array[Translation]:
	var out: Array[Translation] = []
	for p in Loc.po_files():
		out.append(load(p) as Translation)
	return out


func _placeholders(s: String) -> PackedStringArray:
	var re := RegEx.create_from_string(PLACEHOLDER)
	var out := PackedStringArray()
	for m in re.search_all(s):
		out.append(m.get_string())
	return out


func test_po_files_exist_and_load() -> void:
	var files := Loc.po_files()
	assert_int(files.size()).is_greater_equal(5)
	var seen := {}
	for tr in _translations():
		assert_object(tr).is_not_null()
		assert_int(tr.get_message_count()).is_greater(10)
		for id in tr.get_message_list():  # 같은 열쇠가 두 파일에 있으면 어느 번역이 이길지 정해져 있지 않다
			assert_bool(seen.has(id)).override_failure_message("겹친 열쇠: %s" % id).is_false()
			seen[id] = true


## 강화 패 아래 이름 띠는 조각(등급 이름 · 단계 글)을 따로 옮긴다.
func test_card_name_band_parts_translate() -> void:
	Loc.apply(Loc.EN)
	var common := CardTierData.get_default().name_of(CardTier.Tier.COMMON)
	assert_str(Loc.t(common)).is_not_equal(common)
	assert_str(Loc.t("새 강화")).is_not_equal("새 강화")


## 한국어: 모든 번역 열쇠(= 화면 한국어 원문)가 그대로 나온다 — 영어를 한 번 켰다가 돌아와도.
func test_korean_is_untouched() -> void:
	Loc.apply(Loc.EN)
	Loc.apply(Loc.KO)
	assert_bool(Loc.english).is_false()
	assert_str(TranslationServer.get_locale()).is_equal("ko")
	var n := 0
	for tr in _translations():
		for id in tr.get_message_list():
			assert_str(Loc.t(String(id))).is_equal(String(id))
			assert_str(String(TranslationServer.translate(id))).is_equal(String(id))
			n += 1
	assert_int(n).is_greater(900)
	assert_str(Josa.reul("순신")).is_equal("을")
	assert_str(Josa.ro("광개토")).is_equal("로")


## 영어: 열쇠마다 번역이 있고, 빈 번역·한글 남은 번역이 없고, 자리 글자(%d·%s)가 같은 차례로 남아 있다.
func test_english_has_every_message() -> void:
	Loc.apply(Loc.EN)
	assert_bool(Loc.english).is_true()
	var hangul := RegEx.create_from_string("[가-힣]")
	for tr in _translations():
		for id in tr.get_message_list():
			var key := String(id).split(CTX)  # 자리(msgctxt)가 붙은 열쇠 = 자리 + CTX + 원문
			var ko := key[key.size() - 1]
			var en := Loc.t(ko, StringName(key[0]) if key.size() > 1 else &"")
			assert_str(en).override_failure_message("번역 없음: %s" % id).is_not_equal(ko)
			assert_bool(hangul.search(en) == null).override_failure_message("한글 남음: %s → %s" % [id, en]).is_true()
			assert_array(Array(_placeholders(en))).override_failure_message("자리 글자: %s → %s" % [id, en]) \
				.is_equal(Array(_placeholders(ko)))
	assert_str(Josa.reul("Yi Sun-sin")).is_equal("")
	assert_str(DefeatHint.object_particle("순신")).is_equal("")


## 주요 이름(영웅·전장·강화 패)은 영어로 나온다 — 데이터에 새 이름이 생기고 번역을 빠뜨리면 여기서 걸린다.
func test_main_names_are_translated() -> void:
	Loc.apply(Loc.EN)
	var missing: Array[String] = []
	for f in DirAccess.get_files_at("res://data/heroes"):
		var h := load("res://data/heroes".path_join(f)) as HeroData if f.ends_with(".tres") else null
		if h == null:
			continue
		for s in [h.display_name, h.tagline]:
			if s != "" and Loc.t(s) == s:
				missing.append(s)
		for pool: UpgradePool in [h.upgrade_pool, h.major_pool]:
			if pool:
				for u: UpgradeDef in pool.upgrades:
					for s in [u.title, u.description]:
						if s != "" and Loc.t(s) == s:
							missing.append(s)
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages".path_join(f)) as StageTheme if f.ends_with(".tres") else null
		if st and st.title != "" and Loc.t(st.title) == st.title:
			missing.append(st.title)
	assert_array(missing).is_empty()


func test_default_language_follows_device() -> void:
	assert_str(Loc.default_for("ko")).is_equal(Loc.KO)
	assert_str(Loc.default_for("ko_KR")).is_equal(Loc.KO)
	assert_str(Loc.default_for("en")).is_equal(Loc.EN)
	assert_str(Loc.default_for("ja")).is_equal(Loc.EN)


func test_language_saves_and_loads() -> void:
	GameSettings.language = Loc.EN
	GameSettings.save_settings()
	GameSettings.language = ""
	Loc.apply(Loc.KO)
	GameSettings.load_settings()
	assert_str(GameSettings.language).is_equal(Loc.EN)
	assert_bool(Loc.english).is_true()


## 처음 켤 때: 미리 골라 둔 언어, 누르면 바뀌고 확인을 누르면 picked.
func test_pick_screen() -> void:
	var pick: LanguagePick = auto_free(LanguagePick.new())
	add_child(pick)
	pick.size = Vector2(720, 1280)
	pick.open(Loc.EN)
	assert_str(pick.choice).is_equal(Loc.EN)
	var got: Array = []
	pick.picked.connect(func(c: String) -> void: got.append(c))
	var ko := pick.choice_rect(0).get_center()
	pick.handle_touch(ko, true)
	pick.handle_touch(ko, false)
	assert_str(pick.choice).is_equal(Loc.KO)
	assert_array(got).is_empty()
	var ok := pick.ok_rect().get_center()
	pick.handle_touch(ok, true)
	pick.handle_touch(ok, false)
	assert_array(got).is_equal([Loc.KO])
	assert_bool(pick.is_open()).is_false()


## 설정 "언어" 줄: 누르면 한국어 ↔ English, 저장된다.
func test_settings_row_switches_language() -> void:
	var screen: SettingsScreen = auto_free(SettingsScreen.new())
	add_child(screen)
	screen.size = Vector2(720, 1280)
	screen.open()
	var at := screen.row_rect(SettingsScreen.ROWS.find(&"language")).get_center()
	screen.handle_touch(0, at, true)
	screen.handle_touch(0, at, false)
	assert_bool(Loc.english).is_true()
	assert_str(GameSettings.language).is_equal(Loc.EN)
	screen.handle_touch(0, at, true)
	screen.handle_touch(0, at, false)
	assert_bool(Loc.english).is_false()
	assert_str(GameSettings.language).is_equal(Loc.KO)
	screen.close()
