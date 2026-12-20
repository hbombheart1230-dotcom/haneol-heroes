extends GdUnitTestSuite
## 난이도가 한눈에 (사용자 12-08): 전장 패 이김 표시는 고른 난이도로 (보통만 깬 패는 어려움에서 "출전"),
## 옛 저장(난이도 구분 없는 hero_cleared)은 보통으로, 여는 규칙(다음 전장 열림)은 그대로. 바탕·도장·인장 먹은 단계마다 다르고
## 지옥은 원색 빨강이 아닌 숯불 주황. 판 중 작은 인장은 초상 옆 왼쪽 위 (읽기 전용).

const HANGUL := "[가-힣]"

var _old := []


func before_test() -> void:
	_old = [GameSettings.settings_path, GameSettings.hero_cleared, GameSettings.level_cleared, GameSettings.difficulty_id,
		GameSettings.full_unlocked, GameSettings.test_open_all, Loc.english]
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	GameSettings.difficulty_id = &"normal"
	GameSettings.full_unlocked = true  # 전체판 잠금과 따로 본다
	GameSettings.test_open_all = false


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _old[0]
	GameSettings.hero_cleared = _old[1]
	GameSettings.level_cleared = _old[2]
	GameSettings.difficulty_id = _old[3]
	GameSettings.full_unlocked = _old[4]
	GameSettings.test_open_all = _old[5]
	Loc.apply(Loc.EN if _old[6] else Loc.KO)


func _yi() -> HeroData:
	return load("res://data/heroes/yi_sun_sin.tres")


func _select(cleared: Dictionary) -> StageSelect:
	var yi := _yi()
	var stages: Array[StageTheme] = []
	for sid in yi.campaign.ids():
		var path := "res://data/stages/%s.tres" % sid
		stages.append(load(path) if ResourceLoader.exists(path) else StageTheme.new())
		stages[-1].id = sid
	GameSettings.hero_cleared = cleared
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var all: Array[HeroData] = [yi]
	sel.open(yi, CampaignProgress.new(stages, cleared), all)
	return sel


func _s0() -> StringName:
	return _yi().campaign.slots[0].id


## 옛 저장(hero_cleared만): 보통으로 이김. 어려움을 고르면 그 패는 "출전"(아직), 다음 전장은 그대로 열림.
func test_normal_win_is_not_a_hard_win() -> void:
	var sel := _select({"yi_sun_sin": PackedStringArray([String(_s0())])})
	assert_int(sel.shown_state(0)).is_equal(CampaignProgress.State.CLEARED)
	assert_object(sel.seal_of(0)).is_not_null()  # 보통 이긴 패: 어려움 인장
	GameSettings.difficulty_id = &"hard"
	sel._refresh_seals()
	assert_int(sel.shown_level(0)).is_equal(1)
	assert_int(sel.shown_state(0)).is_equal(CampaignProgress.State.OPEN)  # 어려움으로는 아직
	assert_int(sel.state_of(0)).is_equal(CampaignProgress.State.CLEARED)  # 여는 규칙은 보통 이김 그대로
	assert_int(sel.state_of(1)).is_not_equal(CampaignProgress.State.LOCKED)  # 2장 보통 열림
	assert_object(sel.seal_of(0)).is_null()  # 아직 이기지 않은 단계에는 위 단계 인장 없음


## 어려움으로 이기면 어려움에서 이김 (도장은 쪽빛), 그 위 지옥 인장. 지옥을 골라도 그 칸에서 지옥이 아직이면 어려움으로 본다.
func test_hard_win_shows_under_hard_and_hell_falls_back() -> void:
	DifficultyUnlock.mark(&"yi_sun_sin", 1, _s0())
	var sel := _select({"yi_sun_sin": PackedStringArray([String(_s0())])})
	GameSettings.difficulty_id = &"hard"
	sel._refresh_seals()
	assert_int(sel.shown_state(0)).is_equal(CampaignProgress.State.CLEARED)
	var hell := sel.seal_of(0)
	assert_object(hell).is_not_null()
	assert_int(hell.level).is_equal(2)
	GameSettings.difficulty_id = &"hell"
	assert_int(sel.shown_level(0)).is_equal(2)  # 어려움으로 이겨 지옥이 열린 칸
	assert_int(sel.shown_state(0)).is_equal(CampaignProgress.State.OPEN)
	assert_int(sel.shown_level(1)).is_equal(0)  # 2장은 아직 보통만 열림 → 보통으로 본다


## 난이도 단추를 누르면 이김 표시·인장이 바로 그 단계로.
func test_pressing_the_difficulty_button_redraws_marks() -> void:
	var sel := _select({"yi_sun_sin": PackedStringArray([String(_s0())])})
	sel._seal_hint = sel.seal_of(0)  # 처음 한 번 안내가 떠 있는 때
	assert_object(sel.seal_of(0)).is_not_null()
	sel.press(-4)  # 보통 → 어려움 (1장 보통을 이겨 열림)
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	assert_int(sel.shown_state(0)).is_equal(CampaignProgress.State.OPEN)
	assert_object(sel.seal_of(0)).is_null()
	assert_object(sel._seal_hint).is_null()  # 인장이 없어졌으면 처음 한 번 안내도 거둠


## 색: 바탕·인장 먹이 세 단계 모두 다르고, 보통 이김 도장은 예전 인주, 지옥은 원색 빨강이 아닌 숯불 주황(색상 15°~45°).
func test_each_level_looks_different_and_hell_is_not_red() -> void:
	var n := DifficultyLook.of_level(0)
	var h := DifficultyLook.of_level(1)
	var x := DifficultyLook.of_level(2)
	assert_bool(n.screen_tint != h.screen_tint and h.screen_tint != x.screen_tint and n.screen_tint != x.screen_tint).is_true()
	assert_bool(n.seal_ink != h.seal_ink and h.seal_ink != x.seal_ink and n.seal_ink != x.seal_ink).is_true()
	assert_bool(DifficultyLook.stamp_ink(n) == StageCardDrawer.INK_RED).is_true()
	assert_bool(DifficultyLook.stamp_ink(h) != DifficultyLook.stamp_ink(x)).is_true()
	for col: Color in [x.seal_ink, x.wash_color]:
		assert_float(col.h * 360.0).override_failure_message("지옥 먹 색상 %.0f°" % (col.h * 360.0)).is_between(15.0, 45.0)
	assert_float(h.seal_ink.h * 360.0).is_between(190.0, 240.0)  # 쪽빛
	assert_float(n.wash_color.a).is_equal(0.0)  # 보통 바탕은 지금 그대로


## 판 중 인장: 초상(가운데 (70, 72), 반지름 50) 밖, 우두머리 띠(x 200부터) 앞, 화면 왼쪽 위. 세 단계 다 그려진다.
func test_hud_seal_sits_top_left_clear_of_portrait_and_boss_bar() -> void:
	var at := DifficultyLook.HUD_AT
	var r := DifficultyLook.HUD_R + 3.0
	assert_float(at.distance_to(Vector2(70, 72))).is_greater(50.0 + 5.0 + r)
	assert_float(at.x + r).is_less(BossBarDrawer.TOP_FREE.x)
	assert_float(at.y - r).is_greater_equal(0.0)
	var c: Control = auto_free(Control.new())
	add_child(c)
	c.draw.connect(func() -> void:
		for lv in 3:
			DifficultyLook.hud_seal(c, lv))
	c.queue_redraw()
	await get_tree().process_frame


## 영어: 인장 안내 줄에 한글이 남지 않는다 ("푸른 인장" → 색과 상관없는 "이 인장").
func test_seal_hint_in_english() -> void:
	Loc.apply(Loc.EN)
	for lv in [1, 2]:
		var line := StageCardSeal.hint_line(DifficultyLook.of_level(lv), 0)
		assert_object(RegEx.create_from_string(HANGUL).search(line)).override_failure_message(line).is_null()
