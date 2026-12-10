extends GdUnitTestSuite
## 세종 글자 입자는 구운 자모 그림 한 장 (GlyphStripData): 글자마다 draw_string 호출 대신 같은 그림 칸 → 묶임 (2026-12-03).


func test_strip_covers_every_glyph_particle() -> void:
	var found := 0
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
			found += 1
			for i in d.glyphs.length():
				assert_float(st.region(d.glyphs[i]).size.x).override_failure_message(path + " " + d.glyphs[i]).is_greater(0.0)
	assert_int(found).is_greater_equal(2)  # 맞음 글자·내닫기 꼬리 글자


## 2배 해상도: 칸의 글자 크기(구운 F = 칸/cell_k) ≥ 입자 최대 크기(sejong_hit 크기 위 끝 × 최고 단계 배율) × 2.
func test_strip_is_baked_at_twice_the_largest_particle() -> void:
	var st := SkillVfx.strip()
	var hit := load("res://data/vfx/sejong_hit.tres") as SkillVfxData
	assert_float(st.cell_px / st.cell_k).is_greater_equal(hit.size.y * hit.size_mult(99) * 2.0)
	assert_int(st.tex.get_width()).is_equal(st.cell_px * st.cols)
	assert_int(st.tex.get_height()).is_equal(st.cell_px * ceili(st.chars.length() / float(st.cols)))


## 곧은 알파: 반투명 가장자리도 흰색 (투명 바탕에 구워 rgb가 알파만큼 어두우면 물들인 글자 테두리가 검게 나옴, 검토 2026-12-03).
func test_strip_edges_are_white_not_premultiplied() -> void:
	var img := SkillVfx.strip().tex.get_image()
	var edge := 0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			if c.a > 0.1 and c.a < 0.9:
				edge += 1
				assert_float(minf(c.r, minf(c.g, c.b))).override_failure_message("(%d,%d) %s" % [x, y, c]).is_greater(0.95)
				if edge > 40:
					return
	assert_int(edge).is_greater(0)


func test_unknown_glyph_has_no_cell() -> void:
	assert_float(SkillVfx.strip().region("가").size.x).is_equal(0.0)


func test_strip_is_warmed_up() -> void:
	assert_bool(FxWarmup.lazy_paths().has(SkillVfx.GLYPH_STRIP_PATH)).is_true()
