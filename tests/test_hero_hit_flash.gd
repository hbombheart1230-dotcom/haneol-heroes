extends GdUnitTestSuite
## 영웅 맞음 번쩍 (HeroHitFlash·HeroHitFlashData, 12-17): 한지 흰색 → 먹 실루엣 → 풀림 시간표, 구간 안 깜빡임 쉼, 스위치.


func test_timeline_white_then_ink_then_fade() -> void:
	var d := HeroHitFlashData.new()
	assert_that(HeroHitFlash.amounts(-0.01, d)).is_equal(Vector2.ZERO)
	assert_that(HeroHitFlash.amounts(0.0, d)).is_equal(Vector2(1.0, 0.0))
	assert_that(HeroHitFlash.amounts(d.white_time + 0.001, d)).is_equal(Vector2(0.0, d.ink_amount))
	var mid := HeroHitFlash.amounts(d.white_time + d.ink_time + d.fade_time * 0.5, d)
	assert_float(mid.y).is_between(0.0, d.ink_amount)
	assert_that(HeroHitFlash.amounts(d.total() + 0.001, d)).is_equal(Vector2.ZERO)


func test_default_data_is_on_and_only_paper_and_ink() -> void:
	var d := HeroHitFlashData.get_default()
	assert_bool(d.on).is_true()  # 사용자 시험: 기본 새로
	assert_float(d.total()).is_between(0.1, 0.4)  # 무적 깜빡임을 쉬는 구간이 너무 길지 않게


func test_window_follows_data_and_switch_overrides() -> void:
	var d := HeroHitFlashData.get_default()
	assert_bool(HeroHitFlash.in_window(d.total() - 0.001)).is_true()
	assert_bool(HeroHitFlash.in_window(d.total() + 0.001)).is_false()
	HeroHitFlash.override_on = 0
	assert_bool(HeroHitFlash.is_on()).is_false()
	HeroHitFlash.override_on = 1
	assert_bool(HeroHitFlash.is_on()).is_true()
	HeroHitFlash.override_on = -1


func test_drives_needs_ink_shader_sprite() -> void:
	HeroHitFlash.override_on = 1
	var plain: Sprite2D = auto_free(Sprite2D.new())
	assert_bool(HeroHitFlash.drives(plain)).is_false()  # 구운 2D 그림: 이전 번쩍
	var live: Sprite2D = auto_free(Sprite2D.new())
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ink_live.gdshader")
	live.material = m
	assert_bool(HeroHitFlash.drives(live)).is_true()
	HeroHitFlash.override_on = -1
