extends GdUnitTestSuite
## 세종 정음진 모습 (메인 12-15 '가+나'): 어두운 원판 없이 얇은 고리 (모양). 색은 사용자 12-16 "정음진 색상은 이전이 나아" →
## 12-15 전 금빛으로 되돌림 (금 = 무력화 몫 규칙의 사용자 예외, test_color_rules). 12-15 청록은 d69d6036·3e9a3217·3b4c86b9.
## 둥근 금빛 판(앙부일구 sj_s3·해시계 별 판 sj_s4)은 해시계(반격)만. 판정·수치는 그대로.

const HERO := "res://data/heroes/sejong.tres"
const CAST := "res://data/vfx/skill/sejong_jeongeum.tres"
const LOOK := "res://data/feel/stage_look/sejong.tres"


func _tap() -> JeongeumSkill:
	return (load(HERO) as HeroData).kit.tap as JeongeumSkill


static func _teal(c: Color) -> bool:  # 이름은 그대로, 뜻은 금빛 (사용자 12-16): 빨강이 가장 밝고 파랑이 가장 어둡다
	return c.r >= c.g and c.g >= c.b and c.r > 0.75


func test_ring_has_no_dark_plate_and_gold_glyphs() -> void:
	var s := _tap()
	assert_object(s).is_not_null()
	assert_object(s.ring_art).override_failure_message("어두운 자모 원판이 남음").is_null()
	assert_bool(_teal(s.glyph_color)).override_failure_message(str(s.glyph_color)).is_true()
	assert_bool(_teal(s.ring_color)).override_failure_message(str(s.ring_color)).is_true()
	assert_float(s.ring_color.a).is_less_equal(0.5)  # 얇은 고리 (판이 아니게)


func test_numbers_unchanged() -> void:
	var s := _tap()
	assert_float(s.radius).is_equal(110.0)
	assert_float(s.duration).is_equal(2.5)  # 사용자 20.14 "정음진 지속시간이 너무 길어" (12-18, 4.0 → 2.5; 긴 울림 +1.5 → +1)
	assert_int(s.damage).is_equal(12)  # 2.5초로 줄인 만큼 메움 (12-18 메인: 36판 짝 승 16→12, 한 틱 10 → 12)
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


## 패의 글자 줄 (31, GlyphRows): 넓게 = 바깥 큰 글자 줄, 많이 = 가운데에서 퍼지는 물결. 글자 수는 줄고 0장은 그대로.
func _row(chars: int) -> OrbitGlyphs:
	var o := auto_free(OrbitGlyphs.new()) as OrbitGlyphs
	o.glyphs = "ㄱ".repeat(chars)
	o.radius = 170.0
	o.glyph_scale = 0.5
	return o


func test_card_rows_put_big_letters_in_front() -> void:
	var inner := _row(20)
	var plain := _row(24)
	GlyphRows.dress(plain, inner, 0, 0)
	assert_float(plain.glyph_scale).is_equal(0.5)
	assert_int(plain.glyphs.length()).is_equal(24)
	var last := 0.5
	for wide in [1, 2, 3, 4]:
		var o := _row(24)
		GlyphRows.dress(o, inner, SkillRows.pack(1, wide, 0), 0)
		assert_float(o.glyph_scale).is_greater(last)
		assert_int(o.glyphs.length()).is_less(24)
		last = o.glyph_scale
	assert_float(last).is_greater(1.0)
	var done := SkillRows.pack(4, 4, 4)
	var big := _row(24)
	var wave := _row(24)
	GlyphRows.dress(big, inner, done, 0)
	GlyphRows.dress(wave, inner, done, 1)
	assert_float(big.wave_r).is_equal(0.0)
	assert_float(wave.wave_r).is_equal(inner.radius)


func test_wave_leaves_the_middle_and_fades_at_the_hit_ring() -> void:
	var born := GlyphRows.wave_at(0.05, 0.5, 100.0)
	var far := GlyphRows.wave_at(0.45, 0.5, 100.0)
	assert_float(born.x).is_less(far.x)
	assert_float(far.x).is_less_equal(100.0)
	assert_float(far.y).is_less(0.2)
	assert_float(GlyphRows.wave_at(0.2, 0.5, 100.0).y).is_greater(0.9)


func test_echo_rows_start_in_beat_with_the_inner_ring() -> void:
	# 도는 중에 패를 골라 줄을 다시 만들어도 박자(줄 나이 + row_late)가 안쪽 고리 나이와 같다.
	for inner_age: float in [0.0, 0.7, 2.3]:
		for late: float in [0.18, 0.36]:
			assert_float(JeongeumSkill.echo_age(inner_age, late) + late).is_equal_approx(inner_age, 0.0001)
	assert_float(JeongeumSkill.echo_age(0.0, 0.18)).is_equal_approx(-0.18, 0.0001)  # 처음 펼칠 때는 예전과 같다


## 많이만 고른 물결은 판정 고리 글자 바깥에서 태어나 포개지지 않는다 (메인 12-26).
func test_many_wave_is_born_outside_the_inner_letters() -> void:
	var inner := _row(20)
	var wave := _row(24)
	GlyphRows.dress(wave, inner, SkillRows.pack(1, 0, 3), 0)
	var span: Vector2 = wave.get_meta(&"wave_span")
	var gap := inner.radius * (span.x - 1.0)
	assert_float(gap).is_greater_equal(OrbitGlyphs.GLYPH_PX * (inner.glyph_scale + wave.glyph_scale) * 0.5 - 0.01)
	assert_float(GlyphRows.wave_at(0.0, 0.5, inner.radius, span).x).is_greater(inner.radius)


## 유성 터짐 그림: 패 없을 땐 그대로, 커진 몫만 덜 커진다.
func test_meteor_art_grows_less_than_the_hit() -> void:
	assert_float(MeteorSkill.art_r(130.0, 130.0)).is_equal(130.0)
	assert_float(MeteorSkill.art_r(230.0, 130.0)).is_between(150.0, 200.0)
