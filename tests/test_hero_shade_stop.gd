extends GdUnitTestSuite
## 파도격 분신 (32 검토 12-26): 시전이 멈췄거나 영웅이 없으면 베지 않는다.

func test_stopped_or_missing_player_cannot_cut() -> void:
	var c := SkillContext.new()
	assert_bool(HeroShade.can_cut(c, null)).is_false()
	assert_bool(HeroShade.can_cut(null, null)).is_false()
	c.stopped = true
	assert_bool(HeroShade.can_cut(c, null)).is_false()
