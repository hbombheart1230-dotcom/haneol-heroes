extends GdUnitTestSuite
## 정음진 완성의 곧은 노란 부챗살 빼기 (12-25): 완성에서만, 0장·중간은 그대로, 판정은 건드리지 않는다.

const HERO := "res://data/heroes/sejong.tres"


func _tap() -> JeongeumSkill:
	return ((load(HERO) as HeroData).kit.tap as JeongeumSkill).duplicate() as JeongeumSkill  # 올려 둔 자료를 바꾸지 않게 사본


func test_zero_cards_keep_the_old_cast_burst() -> void:
	var s := _tap()
	assert_int(s.no_fans_from_flair).is_equal(3)
	s.vfx_level = 0
	assert_bool(s.skips_cast_burst()).is_false()
	assert_int(s.effective_hit_style()).is_equal(s.hit_style)
	assert_object(s.vfx_cast).is_not_null()


func test_only_the_full_row_drops_the_fans() -> void:
	var s := _tap()
	s.vfx_level = SkillRows.pack(3, 3, 3)
	assert_bool(s.skips_cast_burst()).is_true()
	assert_int(s.effective_hit_style()).is_equal(6)
	s.vfx_level = SkillRows.pack(2, 3, 3)
	assert_bool(s.skips_cast_burst()).is_false()
	assert_int(s.effective_hit_style()).is_equal(s.hit_style)
