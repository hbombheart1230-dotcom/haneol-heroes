extends GdUnitTestSuite
## 세종 글자 입자는 구운 자모 그림 한 장 (GlyphStripData): 글자마다 draw_string 호출 대신 같은 그림 칸 → 묶임 (2026-12-03).


func test_strip_covers_every_glyph_particle() -> void:
	var st := SkillVfx.strip()
	assert_object(st).is_not_null()
	assert_object(st.tex).is_not_null()
	for path in ["res://data/vfx/sejong_hit.tres", "res://data/heroes/dash/sejong.tres"]:
		var res := load(path)
		var datas: Array = [res] if res is SkillVfxData else []
		if res and not res is SkillVfxData:
			for p in res.get_property_list():
				var v: Variant = res.get(p["name"])
				if v is SkillVfxData:
					datas.append(v)
		for d: SkillVfxData in datas:
			if d.shape != SkillVfxData.Shape.GLYPH:
				continue
			for i in d.glyphs.length():
				assert_float(st.region(d.glyphs[i]).size.x).override_failure_message(path + " " + d.glyphs[i]).is_greater(0.0)


## 2배 해상도: 칸의 글자 크기(구운 F = 칸/cell_k) ≥ 입자 최대 크기(60 × 4단계 1.45) × 2.
func test_strip_is_baked_at_twice_the_largest_particle() -> void:
	var st := SkillVfx.strip()
	assert_float(st.cell_px / st.cell_k).is_greater_equal(60.0 * 1.45 * 2.0)
	assert_int(st.tex.get_width()).is_equal(st.cell_px * st.cols)


func test_unknown_glyph_has_no_cell() -> void:
	assert_float(SkillVfx.strip().region("가").size.x).is_equal(0.0)


func test_strip_is_warmed_up() -> void:
	assert_bool(FxWarmup.lazy_paths().has(SkillVfx.GLYPH_STRIP_PATH)).is_true()
