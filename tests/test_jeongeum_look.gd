extends GdUnitTestSuite
## 세종 정음진 모습 (메인 12-15 '가+나'): 해시계와 헷갈리지 않게 청록·흰 글자, 어두운 원판 없이 얇은 고리.
## 둥근 금빛 판(앙부일구 sj_s3·해시계 별 판 sj_s4)은 해시계(반격)만. 판정·수치는 그대로.

const HERO := "res://data/heroes/sejong.tres"
const CAST := "res://data/vfx/skill/sejong_jeongeum.tres"
const LOOK := "res://data/feel/stage_look/sejong.tres"


func _tap() -> JeongeumSkill:
	return (load(HERO) as HeroData).kit.tap as JeongeumSkill


static func _teal(c: Color) -> bool:  # 청록·흰빛: 파랑·초록이 빨강보다 밝다 (금빛은 빨강이 가장 밝다)
	return c.g >= c.r and c.b >= c.r


func test_ring_has_no_dark_plate_and_teal_white_glyphs() -> void:
	var s := _tap()
	assert_object(s).is_not_null()
	assert_object(s.ring_art).override_failure_message("어두운 자모 원판이 남음").is_null()
	assert_bool(_teal(s.glyph_color)).override_failure_message(str(s.glyph_color)).is_true()
	assert_bool(_teal(s.ring_color)).override_failure_message(str(s.ring_color)).is_true()
	assert_float(s.ring_color.a).is_less_equal(0.5)  # 얇은 고리 (판이 아니게)


func test_numbers_unchanged() -> void:
	var s := _tap()
	assert_float(s.radius).is_equal(110.0)
	assert_float(s.duration).is_equal(4.0)
	assert_int(s.damage).is_equal(10)
	assert_float(s.cooldown).is_equal(6.0)
	assert_int(s.max_rings).is_equal(2)
	assert_float(s.glyph_hit_radius).is_equal(46.0)


func test_cast_burst_has_no_plate_and_no_gold() -> void:
	var v := load(CAST) as SkillVfxData
	assert_bool(v.has_decal()).override_failure_message("펼칠 때 자모 원판").is_false()
	assert_bool(_teal(v.color)).override_failure_message(str(v.color)).is_true()
	assert_bool(_teal(v.glow_color)).override_failure_message(str(v.glow_color)).is_true()
	var hit := _tap().vfx_impact
	assert_bool(_teal(hit.color)).override_failure_message("맞을 때 불꽃 " + str(hit.color)).is_true()
	var mark := _tap().vfx_hit
	assert_bool(_teal(mark.color) and _teal(mark.hit_mark_color)).override_failure_message("맞은 표시 " + str(mark.hit_mark_color)).is_true()


func test_stage_3_and_4_add_no_round_plate() -> void:
	var look := load(LOOK) as SkillStageLook
	for stage in [3, 4]:
		var acc := look.active(stage)
		assert_bool(acc.size() > 0).override_failure_message("단계 %d 새 모습 없음" % stage).is_true()
		for a: StageAccent in acc:
			assert_bool(a.vfx.has_decal()).override_failure_message("단계 %d 판: %s" % [stage, a.vfx.resource_path]).is_false()
			assert_bool(_teal(a.vfx.color)).override_failure_message(a.vfx.resource_path).is_true()


func test_other_glyph_rings_keep_gold_by_default() -> void:
	var s := JeongeumSkill.new()
	assert_object(s.glyph_color).is_equal(UiStyle.GOLD)
	assert_float(s.ring_color.a).is_equal_approx(0.25, 0.001)
	var o := OrbitGlyphs.new()
	assert_object(o.glyph_color).is_equal(UiStyle.GOLD)
	o.free()


## 글자 칸이 글자보다 좁으면 글자가 통째로 잘려 안 그려진다 (예전 0.96칸: 그동안 보이던 자모는 밑 그림 glyphs.png였다).
func test_every_ring_glyph_fits_its_box() -> void:
	var s := _tap()
	var chars := s.glyphs + s.top_plus_text + "ㄱㄴㄷㄹㅁㅂㅅㅇㅈㅊㅋㅌㅍㅎ"
	for ch in chars:
		var wide := UiStyle.TITLE_FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, OrbitGlyphs.GLYPH_PX).x
		assert_float(wide).override_failure_message("%s %.1f" % [ch, wide]).is_less(float(OrbitGlyphs.GLYPH_BOX))
