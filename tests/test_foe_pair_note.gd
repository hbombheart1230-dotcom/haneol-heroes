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
	assert_bool(FoePairNote.show_line("방패를 돌아가라", UiStyle.PAPER, d)).is_true()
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
	var d := FoePairs.table()
	for m in d.moves:
		assert_int(m.call_text.length()).is_less_equal(9)
