extends GdUnitTestSuite
## 전체판 잠금을 켠 상태(enforcing)에서 세 곳 — 전장 칸·원정 단추·난이도 단추 — 무료 이용자가 누를 때 (메인 12-07 (가)):
##  ① 열림 조건을 아직 못 채운 잠긴 전장 칸 → 여는 조건 글 (구매 창 없음). 원정·난이도 단추는 조건 전에도 창 + 조건 (사용자 12-22)
##  ② 조건은 채웠지만 사야 하는 곳 → 구매 창 ("구매 안내는 다음 단계가 열릴 차례에")
## 한국어·영어 둘 다: 영어면 알림·구매 창 글에 한글이 남지 않는다 (Codex 18.3: 구매 화면 글).

const HANGUL := "[가-힣]"

var _old := []


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.settings_path, GameSettings.level_cleared, GameSettings.difficulty_id,
		GameSettings.test_open_all, Loc.english, GameSettings.hero_cleared]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = false
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}  # 보통 깸으로 센다: 앞 스위트가 남긴 깸이 '조건 전' 단계를 흐리지 않게
	GameSettings.difficulty_id = &"normal"
	GameSettings.test_open_all = false
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true  # 출시 판처럼 켬
	FullUnlock.rules_override = r


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = _old[0]
	GameSettings.settings_path = _old[1]
	GameSettings.level_cleared = _old[2]
	GameSettings.difficulty_id = _old[3]
	GameSettings.test_open_all = _old[4]
	Loc.apply(Loc.EN if _old[5] else Loc.KO)
	GameSettings.hero_cleared = _old[6]
	FullUnlock.rules_override = null


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _progress(cleared: Dictionary = {}) -> CampaignProgress:
	var stages: Array[StageTheme] = []
	for h in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for sid in _hero(h).campaign.ids():
			stages.append(load("res://data/stages/%s.tres" % sid) if ResourceLoader.exists("res://data/stages/%s.tres" % sid) else StageTheme.new())
			stages[-1].id = sid
	return CampaignProgress.new(stages, cleared)


func _select(hero: HeroData, cleared: Dictionary) -> StageSelect:
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var all: Array[HeroData] = [_hero("yi_sun_sin"), _hero("sejong")]
	sel.open(hero, _progress(cleared), all)
	return sel


## 조건 전 원정·난이도 (사용자 12-22 "보통을 깨야 어려움할수 있다 하지만 구매는 할수있게"): 구매 창 + 조건 글.
func _asks_waiting(sel: StageSelect, what: String, english: bool) -> void:
	var panel := sel.purchase_panel
	assert_bool(panel.visible).override_failure_message("%s: no purchase panel" % what).is_true()
	assert_str(panel.condition).override_failure_message("%s: no condition" % what).is_not_empty()
	if english:
		for line in [panel.reason, panel.condition, panel.price_line()]:
			assert_object(RegEx.create_from_string(HANGUL).search(line)).override_failure_message("%s: %s" % [what, line]).is_null()
	panel.close()


## ① 조건 글 (잠긴 전장 칸): 구매 창이 안 뜨고 알림 줄에 조건. ② 구매 창: 뜨고 까닭 줄이 있다. 영어면 둘 다 한글 없음.
func _says(sel: StageSelect, what: String, english: bool) -> void:
	assert_bool(sel.purchase_panel.visible).override_failure_message("%s: purchase panel" % what).is_false()
	assert_str(sel.notice).override_failure_message("%s: no reason" % what).is_not_empty()
	if english:
		assert_object(RegEx.create_from_string(HANGUL).search(sel.notice)).override_failure_message("%s: %s" % [what, sel.notice]).is_null()


func _asks(sel: StageSelect, what: String, english: bool) -> void:
	var panel := sel.purchase_panel
	assert_bool(panel.visible).override_failure_message("%s: no purchase panel" % what).is_true()
	assert_str(panel.reason).override_failure_message("%s: no reason" % what).is_not_empty()
	if english:
		for line in [panel.reason, panel.status_line(), panel.price_line(), Loc.t("전체판 열기"), Loc.t("전체판 사기"), Loc.t("구매 복원")]:
			assert_object(RegEx.create_from_string(HANGUL).search(line)).override_failure_message("%s: %s" % [what, line]).is_null()
	panel.close()


func _all_three(english: bool) -> void:
	var sj := _hero("sejong")
	var yi := _hero("yi_sun_sin")
	var sj0 := String(sj.campaign.slots[0].id)
	var yi0 := String(yi.campaign.slots[0].id)
	# 전장 칸: 세종 2장
	var sel := _select(sj, {})
	assert_int(sel.state_of(1)).is_equal(CampaignProgress.State.LOCKED)
	assert_bool(sel.press(1)).is_false()
	_says(sel, "slot before 1장", english)
	sel = _select(sj, {"sejong": PackedStringArray([sj0])})
	assert_int(sel.state_of(1)).is_equal(CampaignProgress.State.PAID)
	assert_bool(sel.press(1)).is_false()
	_asks(sel, "slot after 1장", english)
	# 원정 단추: 순신
	sel = _select(yi, {})
	assert_bool(sel.press(-2)).is_false()
	_asks_waiting(sel, "expedition before 1장", english)
	assert_str(sel.progress.expedition_reason(yi)).is_not_equal(Loc.t(FullUnlock.LOCK_LABEL))  # 조건 글이 먼저
	sel = _select(yi, {"yi_sun_sin": PackedStringArray([yi0])})
	assert_bool(sel.press(-2)).is_false()
	_asks(sel, "expedition after 1장", english)
	# 난이도 단추: 순신 1장 (칸마다 열림 — 1장 보통을 이기면 1장 어려움 차례)
	GameSettings.level_cleared = {}
	sel = _select(yi, {"sejong": PackedStringArray(["gyeongbokgung_1433"])})  # 다른 영웅으로는 이겨 본 사람
	sel.notice = ""
	sel.press(-4)
	_asks_waiting(sel, "difficulty before 보통", english)
	DifficultyUnlock.mark(yi.id, 0, StringName(yi0))
	sel = _select(yi, {"yi_sun_sin": PackedStringArray([yi0])})
	sel.press(-4)
	_asks(sel, "difficulty after 보통", english)
	assert_str(String(GameSettings.difficulty_id)).is_equal("normal")  # 사기 전엔 보통 그대로
	GameSettings.level_cleared = {}


func test_three_places_in_korean() -> void:
	Loc.apply(Loc.KO)
	_all_three(false)
	var sel := _select(_hero("sejong"), {})
	sel.press(1)
	assert_str(sel.notice).is_equal("앞 전장을 이기면 열립니다")
	sel = _select(_hero("sejong"), {"sejong": PackedStringArray([String(_hero("sejong").campaign.slots[0].id)])})
	sel.press(1)
	assert_str(sel.purchase_panel.reason).is_equal("이 전장은 전체판에서 열립니다")


func test_three_places_in_english() -> void:
	Loc.apply(Loc.EN)
	_all_three(true)
	var sel := _select(_hero("yi_sun_sin"), {"yi_sun_sin": PackedStringArray([String(_hero("yi_sun_sin").campaign.slots[0].id)])})
	sel.press(-2)
	assert_str(sel.purchase_panel.reason).is_equal(Loc.t("원정은 전체판에서 열립니다"))  # 글은 PO가 정한다. 한글이 남지 않는지는 _all_three가 본다
	assert_str(sel.purchase_panel.status_line()).is_not_empty()


## 산 뒤에는 세 곳 모두 구매 창 없이 그 규칙대로 (조건을 채운 곳은 열림).
func test_after_buying_nothing_asks_to_buy() -> void:
	GameSettings.full_unlocked = true
	var yi := _hero("yi_sun_sin")
	var sel := _select(_hero("sejong"), {"sejong": PackedStringArray([String(_hero("sejong").campaign.slots[0].id)])})
	assert_int(sel.state_of(1)).is_equal(CampaignProgress.State.OPEN)
	sel = _select(yi, {"yi_sun_sin": PackedStringArray([String(yi.campaign.slots[0].id)])})
	assert_bool(sel.press(-2)).is_true()
	assert_bool(sel.purchase_panel.visible).is_false()
