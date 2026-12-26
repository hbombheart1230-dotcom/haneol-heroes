extends GdUnitTestSuite
## 칼바람 외줄기 막타 (32, 검토 12-26): 맞는 폭이 보이는 초승달 폭의 90~105%, 닿는 끝은 line_len (340) 안.

func _skill(r: float) -> BladeStormSkill:
	var s := BladeStormSkill.new()
	s.radius = r
	s.cone_deg = 70.4
	s.line_k = 1
	s.line_len = 340.0
	s.look = BladeStormLook.new()
	s.look.crescent = YiCrescentData.new()
	return s


func test_hit_width_matches_visible_width() -> void:
	for r: float in [400.0, 524.0, 700.0]:
		var s := _skill(r)
		var vis := BladeLineFly.visible_width(s)
		var hit := (vis * BladeLineFly.WIDTH_K * 0.5 + BladeLineFly.ON_LINE_PAD) * 2.0
		assert_float(hit / vis).is_between(0.9, 1.05)
		var c := Vector2.ZERO
		var d := Vector2.RIGHT
		assert_bool(s.on_line(c, d, Vector2(200.0, hit * 0.5 - 1.0))).is_true()
		assert_bool(s.on_line(c, d, Vector2(200.0, hit * 0.5 + 2.0))).is_false()
		assert_bool(s.on_line(c, d, Vector2(341.0, 0.0))).is_false()


func test_no_look_still_has_line() -> void:
	var s := _skill(524.0)
	s.look = null
	assert_bool(s.on_line(Vector2.ZERO, Vector2.RIGHT, Vector2(200.0, 0.0))).is_true()
