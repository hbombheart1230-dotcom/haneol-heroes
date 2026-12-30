extends GdUnitTestSuite
## 파도격 분신 (32 검토 12-26): 시전이 멈췄거나 영웅이 없으면 베지 않는다.

func test_stopped_or_missing_player_cannot_cut() -> void:
	var c := SkillContext.new()
	assert_bool(HeroShade.can_cut(c, null)).is_false()
	assert_bool(HeroShade.can_cut(null, null)).is_false()
	c.stopped = true
	assert_bool(HeroShade.can_cut(c, null)).is_false()


## 사임당식 (38): 획은 맞기 0.12초 앞부터 그어져 맞는 순간 다 그어지고 가장 진하다. 앞서 시작해도 분신이 나타난 뒤다.
func test_the_stroke_is_drawn_before_the_hit() -> void:
	var s := HeroShade.SWING
	assert_float(s.peak_t()).is_greater_equal(0.12)
	assert_float(s.shown(s.peak_t())).is_equal_approx(1.0, 0.001)
	assert_float(s.ink(s.peak_t())).is_greater(s.ink(0.0))
	assert_float(HeroShade.RUN + HeroShade.BREATH - s.peak_t()).is_greater(HeroShade.RUN * 0.8)
