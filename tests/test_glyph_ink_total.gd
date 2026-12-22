extends GdUnitTestSuite
## 글자 조각 전체 방울 수 한 번만 세기 (12-22): 써진 몫마다 찍을 방울 수는 예전 셈(매번 dots 크기)과 같고, 같은 몫은 다시 안 그린다.


func test_shown_count_matches_direct_count() -> void:
	var d: GlyphWriteData = load("res://data/vfx/glyph_write.tres")
	var g: GlyphInk = auto_free(GlyphInk.new())
	g.ch = "ㅋ"
	g.data = d
	var total := JamoStrokes.dots("ㅋ", d.spacing, d.press, d.taper).size()
	assert_int(total).is_greater(2)
	for v in [0.0, 0.1, 0.37, 0.5, 0.99, 1.0]:
		g.set_shown(v)
		assert_int(g._n).is_equal(0 if v <= 0.0 else ceili(total * v))


func test_same_shown_does_not_redraw() -> void:
	var d: GlyphWriteData = load("res://data/vfx/glyph_write.tres")
	var g: GlyphInk = auto_free(GlyphInk.new())
	g.ch = "ㄱ"
	g.data = d
	assert_bool(g.set_shown(0.5)).is_true()
	assert_bool(g.set_shown(0.5)).is_false()
	assert_bool(g.set_shown(1.0)).is_true()
	assert_bool(g.set_shown(1.0)).is_false()
