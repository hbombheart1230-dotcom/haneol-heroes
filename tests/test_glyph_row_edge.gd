extends CardsV4Rig
## 정음진의 맨 바깥 글자 줄은 맞는 끝을 넘어서지 않는다 (31, 메인 12-26): 글자에 닿은 졸병이 안 맞는 일이 없게.

const OVER := 1.05


func after_test() -> void:
	super.after_test()
	for n in get_children():
		if n is OrbitGlyphs or n is GlyphWideBand:
			n.free()


## [맨 바깥 글자 줄의 가운데 반지름, 맞는 끝]: 넓게 wide장, 많이 many장, 모습 칸 flair로 고리를 실제로 펼쳐 한 박자 동안 잰다.
func _edges(wide: int, many: int, flair: int) -> Vector2:
	_build(SEJONG)
	var s := SEJONG.kit.tap.duplicate() as JeongeumSkill
	s.vfx_level = SkillRows.pack(flair, wide, many)
	s.wide_px = 48.0 * wide
	s = SkillGrowthData.get_default().scaled_def(s) as JeongeumSkill
	ctx.skill = s
	var inner := s._ring(ctx, s.radius, s.spin, Vector2.ZERO, null)
	s.echo_rings(ctx, inner, Vector2.ZERO, null)
	var far := inner.radius + inner.draw_offset
	for o in inner.echoes:
		for i in 60:
			if o.wave_r > 0.0:
				o._age = i * o.hit_interval / 60.0
				GlyphRows.ripple(o)
			far = maxf(far, o.radius + o.draw_offset)
	var band := GlyphWideBand.of(inner)
	var edge := inner.radius + inner.glyph_radius + (band.width if band else 0.0)
	for n in inner.echoes + [inner]:
		n.free()
	return Vector2(far, edge)


const SEJONG := preload("res://data/heroes/sejong.tres")


func test_outermost_letters_stay_inside_the_hit_edge() -> void:
	for wide in [0, 1, 2, 3, 4]:
		for many in [1, 2, 3, 4]:
			for flair in [1, 2, 3, 4]:
				var e := _edges(wide, many, flair)
				if flair == 4:
					print("[sj-row] 넓게 %d 많이 %d 글자 줄 %.0f 맞는 끝 %.0f" % [wide, many, e.x, e.y])
				assert_float(e.x).override_failure_message("넓게 %d 많이 %d 모습 %d: 글자 줄 %.0f > 맞는 끝 %.0f" % [wide, many, flair, e.x, e.y]).is_less_equal(e.y * OVER)


## 맞는 곳은 그대로: 많이만 고르면 고리 110 + 글자 46.
func test_hit_edge_is_unchanged() -> void:
	for many in [1, 2, 3, 4]:
		assert_float(_edges(0, many, 2).y).is_equal_approx(156.0, 0.01)


## 줄을 뺀 뒤에도 많이는 장마다 보이는 글자가 는다 (맞는 글자 수는 그대로).
func test_each_many_card_shows_more_letters() -> void:
	var last := 0
	for many in [1, 2, 3, 4]:
		_build(SEJONG)
		var s := SEJONG.kit.tap.duplicate() as JeongeumSkill
		s.vfx_level = SkillRows.pack(maxi(many, 1), 0, many)
		ctx.skill = s
		var inner := s._ring(ctx, s.radius, s.spin, Vector2.ZERO, null)
		var hits := inner.hit_count
		s.echo_rings(ctx, inner, Vector2.ZERO, null)
		var seen := inner.glyphs.length()
		for o in inner.echoes:
			seen += o.glyphs.length()
		print("[sj-row] 많이 %d장 보이는 글자 %d" % [many, seen])
		assert_int(seen).is_greater(last)
		assert_int(inner.hit_count).is_equal(hits)
		last = seen
		for x in inner.echoes + [inner]:
			x.free()
