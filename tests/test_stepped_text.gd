extends GdUnitTestSuite
## SteppedText: 크기가 매 틀 바뀌는 글자는 8px 단위 크기로만 그린다 (글자 그림을 크기마다 새로 만들지 않게).


func test_base_px_is_the_next_step_and_keeps_exact_steps() -> void:
	assert_int(SteppedText.base_px(104)).is_equal(104)  # '광폭' 외침 쉬는 크기 그대로
	assert_int(SteppedText.base_px(105)).is_equal(112)
	assert_int(SteppedText.base_px(130)).is_equal(136)
	assert_int(SteppedText.base_px(72)).is_equal(72)  # 경복궁 가림 글자 처음·끝 (120 × 0.6, × 1.2)
	assert_int(SteppedText.base_px(144)).is_equal(144)
	assert_int(SteppedText.base_px(1)).is_equal(SteppedText.STEP)


## 외침이 튀어나오는 동안(104 → 130) 쓰는 단위 크기는 몇 개뿐이다 (전에는 크기 27개).
func test_roar_pop_uses_few_sizes() -> void:
	var d := load("res://data/combat/boss_frenzy.tres") as BossFrenzyData
	var sizes := {}
	for i in 60:
		var t := i / 59.0 * 0.2
		var px := int(d.roar_label_size * (1.0 + 0.25 * maxf(0.0, 1.0 - t * 5.0)))
		sizes[SteppedText.base_px(px)] = true
	assert_int(sizes.size()).is_less_equal(5)


## 줄여 그린 폭은 그 크기로 잰 폭과 거의 같다 (가운데 맞춤이 그대로).
func test_width_matches_the_real_size_closely() -> void:
	var f := UiStyle.TITLE_FONT
	for px in [75, 99, 131]:
		var real := f.get_string_size("ㄱ", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		assert_float(SteppedText.width(f, "ㄱ", px)).is_equal_approx(real, real * 0.08)
