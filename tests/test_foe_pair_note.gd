extends GdUnitTestSuite
## 협공 안내 띠 (FoePairNote): 종류마다 처음 몇 번만, 빨강 아님, 다른 띠가 없을 자리가 없으면 안 뜬다.

var _tips: PackedStringArray
var _on: bool
var _path: String


func before_test() -> void:
	_tips = GameSettings.tips_seen.duplicate()
	_on = GameSettings.tips_enabled
	_path = GameSettings.settings_path
	GameSettings.settings_path = "user://test_foe_pair_note.cfg"
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.tips_enabled = true


func after_test() -> void:
	GameSettings.tips_seen = _tips
	GameSettings.tips_enabled = _on
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.settings_path))
	GameSettings.settings_path = _path


func test_each_kind_shows_only_the_first_few_times() -> void:
	var times := FoePairs.table().note_times
	for i in times:
		assert_bool(FoePairNote.fresh(1, times)).is_true()
		FoePairNote.count_up(1, times)
	assert_bool(FoePairNote.fresh(1, times)).is_false()
	assert_bool(FoePairNote.fresh(0, times)).override_failure_message("다른 종류는 따로 센다").is_true()
	GameSettings.tips_enabled = false
	assert_bool(FoePairNote.fresh(0, times)).is_false()


func test_line_goes_up_once_and_yields_to_another_tip() -> void:
	var hud: Control = auto_free(Control.new())
	add_child(hud)
	var tip := FirstTimeTip.attach(hud)
	var d := FoePairs.table()
	assert_bool(FoePairNote.show_line("방패를 휘청이게 하라", UiStyle.PAPER, d)).is_true()
	assert_bool(FoePairNote.show_line("앞뒤에서 온다", UiStyle.PAPER, d)).is_true()
	assert_int(hud.get_children().filter(func(c: Node) -> bool: return c is FoePairNote).size()).is_equal(1)
	tip.current = TipData.new()
	tip._left = 1.0
	assert_bool(FoePairNote.show_line("앞뒤에서 온다", UiStyle.PAPER, d)).is_false()


func test_place_steps_aside_for_heads() -> void:
	var d := FoePairs.table()
	var view := Vector2(720, 1280)
	assert_float(FoePairNote.pick_y(view, 260.0, d, [])).is_equal(d.note_ys[0])
	var head: Array[Rect2] = [Rect2(280, 150, 160, 130)]
	assert_float(FoePairNote.pick_y(view, 260.0, d, head)).is_greater(0.24)


func test_lines_are_short() -> void:
	# 9자 넘지 않기 대신 실제 띠 너비로 (메인 12-26: "방패를 휘청이게 하라" 11자): 한국어·영어 모두 화면(720) 반을 안 넘는다.
	var d := FoePairs.table()
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for text: String in d.moves.map(func(m: FoePairMoveData) -> String: return m.call_text) + [d.break_text]:
			var s := Loc.t(text)
			var w := UiStyle.TITLE_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, d.text_px).x + d.text_px * 1.6
			assert_float(w).override_failure_message("%s: %.0fpx" % [s, w]).is_less_equal(360.0)
			if lang == Loc.EN:
				assert_str(s).override_failure_message("영어가 없다: " + s).is_not_equal(text)
	Loc.apply(Loc.KO)


## 외침 띠는 먼저 치는 쪽에서 영웅으로 오는 붉은 예고의 길을 비킨다 (메인 12-26). 적이 위·아래·옆·비스듬히 있어도.
func test_line_keeps_off_the_first_red_tell() -> void:
	var d := FoePairs.table()
	var view := Vector2(720, 1280)
	var hero := view * 0.5
	for deg in range(0, 360, 30):
		var road := FoePairLook.lane(hero + Vector2.from_angle(deg_to_rad(deg)) * 300.0, hero)
		var box := FoePairNote._box(view, 360.0, FoePairNote.pick_y(view, 360.0, d, road), d.text_px)
		for r in road:
			assert_bool(box.intersects(r)).override_failure_message("%d도" % deg).is_false()
