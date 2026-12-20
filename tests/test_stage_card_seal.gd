extends GdUnitTestSuite
## 전장 고르기 나안 (사용자 12-08): 깬 패의 다음 단계 인장 단추 (StageCardSeal) — 언제 보이나, 누르면 그 단계로 바로 그 전장,
## 오른쪽 아래 한 손 자리, 새로 열린 다음 전장 패가 빛남, 인장 뜻 안내는 처음 한 번만.

const ALL := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "yodong_402",
	"tsushima_1419", "chochungdo2_garden", "noryang_1598", "silla_relief_400", "four_garrisons_1443", "mukpodo_garden"]

var _old_path: String
var _old_id: StringName
var _old_level: Dictionary
var _old_hero: Dictionary
var _old_tips: PackedStringArray
var _old_tips_on: bool
var yi: HeroData


func before_test() -> void:
	_old_path = GameSettings.settings_path
	_old_id = GameSettings.difficulty_id
	_old_level = GameSettings.level_cleared
	_old_hero = GameSettings.hero_cleared
	_old_tips = GameSettings.tips_seen
	_old_tips_on = GameSettings.tips_enabled
	GameSettings.tips_enabled = true
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.difficulty_id = &"normal"
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	GameSettings.tips_seen = PackedStringArray()
	yi = load("res://data/heroes/yi_sun_sin.tres")


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _old_path
	GameSettings.difficulty_id = _old_id
	GameSettings.level_cleared = _old_level
	GameSettings.hero_cleared = _old_hero
	GameSettings.tips_seen = _old_tips
	GameSettings.tips_enabled = _old_tips_on


func _progress(cleared_normal: Array) -> CampaignProgress:
	var stages: Array[StageTheme] = []
	for id: String in ALL:
		stages.append(load("res://data/stages/%s.tres" % id))
	for sid: String in cleared_normal:
		DifficultyUnlock.mark(yi.id, 0, StringName(sid))
	return CampaignProgress.new(stages, {"yi_sun_sin": PackedStringArray(cleared_normal)})


func _ids() -> Array:
	return Array(yi.campaign.ids()).map(func(s: StringName) -> String: return String(s))


func _select(p: CampaignProgress) -> StageSelect:
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	sel.open(yi, p)
	return sel


func test_no_seal_until_hard_opens_then_one_level_up_per_stage() -> void:
	var ids := _ids()
	var p := _progress([ids[0]])  # 사용자 2026-12-07: 1장 보통을 이기면 1장 어려움
	assert_str(String(StageCardSeal.next_level(yi, yi, p, ids[0]).id)).is_equal("hard")
	assert_object(StageCardSeal.next_level(yi, yi, p, ids[1])).is_null()  # 2장은 보통을 아직 안 이김
	p = _progress(ids)
	for sid: String in ids:
		assert_str(String(StageCardSeal.next_level(yi, yi, p, sid).id)).is_equal("hard")
	DifficultyUnlock.mark(yi.id, 1, StringName(ids[0]))
	assert_str(String(StageCardSeal.next_level(yi, yi, p, ids[0]).id)).is_equal("hell")  # 1장 어려움을 이기면 1장 지옥
	assert_str(String(StageCardSeal.next_level(yi, yi, p, ids[1]).id)).is_equal("hard")
	DifficultyUnlock.mark(yi.id, 2, StringName(ids[0]))
	assert_object(StageCardSeal.next_level(yi, yi, p, ids[0])).is_null()  # 다 이김


func test_seal_press_starts_that_stage_at_that_level() -> void:
	var ids := _ids()
	var sel := _select(_progress(ids))
	var picked := []
	sel.stage_picked.connect(func(id: StringName) -> void: picked.append(id))
	var r := StageCardSeal.rect(sel.card_rect(1))
	assert_object(sel.seal_of(1)).is_not_null()
	assert_int(sel.what_at(r.get_center())).is_equal(-11)
	assert_int(sel.what_at(sel.card_rect(1).position + Vector2(40, 40))).is_equal(1)  # 패의 나머지는 그대로 패
	sel.handle_touch(0, r.get_center(), true)
	assert_bool(sel.handle_touch(0, r.get_center(), false)).is_true()
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	assert_array(picked).is_equal([StringName(ids[1])])
	assert_bool(sel.visible).is_false()


func test_seal_sits_bottom_right_in_the_card_at_finger_size() -> void:
	var sel := _select(_progress(_ids()))
	for i in sel.slot_count():
		var card := sel.card_rect(i)
		var r := StageCardSeal.rect(card)
		assert_bool(card.encloses(r)).is_true()
		assert_float(r.size.x).is_greater_equal(88.0)
		assert_float(r.size.y).is_greater_equal(88.0)
		assert_float(r.get_center().x).is_greater(card.get_center().x + card.size.x * 0.25)  # 오른쪽 칸
		assert_float(r.get_center().y).is_greater(card.get_center().y)  # 패 아래쪽 반
		assert_float(r.position.y).is_greater(1280.0 * 0.3)  # 화면 위 1/3 밖 (엄지 자리)


func test_next_stage_glows_after_the_one_before_is_won() -> void:
	var ids := _ids()
	var sel := _select(_progress([ids[0]]))
	assert_bool(sel.highlight(0)).is_false()
	assert_bool(sel.highlight(1)).is_true()  # 새로 열린 다음 전장
	assert_bool(sel.highlight(2)).is_false()  # 잠김
	assert_object(sel.seal_of(0)).is_not_null()  # 1장 보통을 이겨 1장 어려움 인장 (사용자 2026-12-07)
	assert_object(sel.seal_of(1)).is_null()  # 2장은 아직 안 이김


func test_seal_hint_only_the_first_time() -> void:
	var ids := _ids()
	var sel := _select(_progress([]))
	assert_object(sel._seal_hint).is_null()  # 인장이 없으면 안내도 없고 본 것으로 치지 않는다
	assert_bool(GameSettings.tips_seen.has(String(StageCardSeal.TIP))).is_false()
	sel.open(yi, _progress(ids))
	assert_object(sel._seal_hint).is_not_null()
	assert_str(StageCardSeal.hint_line(sel._seal_hint)).contains("어려움")
	assert_bool(GameSettings.tips_seen.has(String(StageCardSeal.TIP))).is_true()
	sel.open(yi, _progress(ids))
	assert_object(sel._seal_hint).is_null()  # 두 번째부터는 안 뜬다
	var cfg := ConfigFile.new()  # 저장됨 (load_settings는 다른 설정까지 덮으니 파일만 읽는다)
	assert_int(cfg.load(GameSettings.settings_path)).is_equal(OK)
	assert_bool(PackedStringArray(cfg.get_value("game", "tips_seen", [])).has(String(StageCardSeal.TIP))).is_true()


func test_no_seal_hint_when_tips_are_off() -> void:
	GameSettings.tips_enabled = false
	var sel := _select(_progress(_ids()))
	assert_object(sel._seal_hint).is_null()
	assert_bool(GameSettings.tips_seen.has(String(StageCardSeal.TIP))).is_false()  # 켜면 그때 한 번


func test_no_seal_on_open_or_locked_cards() -> void:
	var ids := _ids()
	for sid: String in ids:
		DifficultyUnlock.mark(yi.id, 0, StringName(sid))  # 어려움 열림
	var sel := _select(_progress([ids[0]]))  # 화면 진행은 첫 전장만 깸
	assert_object(sel.seal_of(0)).is_not_null()
	for i in range(1, sel.slot_count()):
		assert_object(sel.seal_of(i)).is_null()  # 열림·잠김 패엔 인장 없음 (출전 단추·자물쇠 그대로)


func test_seal_press_released_on_card_body_does_nothing() -> void:
	var sel := _select(_progress(_ids()))
	var picked := []
	sel.stage_picked.connect(func(id: StringName) -> void: picked.append(id))
	sel.handle_touch(0, StageCardSeal.rect(sel.card_rect(1)).get_center(), true)
	sel.handle_touch(0, sel.card_rect(1).position + Vector2(40, 40), false)
	assert_array(picked).is_empty()
	assert_str(String(GameSettings.difficulty_id)).is_equal("normal")


func test_hell_seal_press_sets_hell() -> void:
	var ids := _ids()
	var p := _progress(ids)
	for sid: String in ids:
		DifficultyUnlock.mark(yi.id, 1, StringName(sid))
	var sel := _select(p)
	assert_str(String(sel.seal_of(0).id)).is_equal("hell")
	var at := StageCardSeal.rect(sel.card_rect(0)).get_center()
	sel.handle_touch(0, at, true)
	assert_bool(sel.handle_touch(0, at, false)).is_true()
	assert_str(String(GameSettings.difficulty_id)).is_equal("hell")


func test_screen_words_are_plain_korean() -> void:
	var hard := DifficultyList.get_default().entry(&"hard")
	var hell := DifficultyList.get_default().entry(&"hell")
	for line in [StageCardSeal.hint_line(hard), StageCardSeal.hint_line(hell)]:
		assert_bool(RegEx.create_from_string("[A-Za-z]").search(line) == null).is_true()
		assert_int(line.length()).is_less(40)  # 한 줄
	assert_bool(StageCardSeal.hint_line(hard, 0).contains("기술 모습")).is_true()  # 보상 = 기술 모습 단계 (LookTier)
	assert_bool(StageCardSeal.hint_line(hard, LookTier.MAX).contains("기술")).is_false()  # 끝 단계면 보상 말 없음
