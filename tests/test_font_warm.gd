extends GdUnitTestSuite
## 판 시작 글자 예열 (FxWarmup.warm_texts): 싸우는 중 튀며 커지는 HUD 글자(경지 오름·경지 수·타 수·물결 제목·피해 숫자)가
## 그리는 글꼴 크기·테두리를 모두 미리 그린다. 글꼴은 크기·테두리마다 글자판을 새로 만들어 올리므로, 빠진 크기가 있으면
## 싸우는 중 처음 그 크기가 나올 때 폰(S20)이 멈칫했다 (한산 첫 경지 오름 85~126ms, 끊김 12-05).


func _has(list: Array, text_part: String, px: int, outline_px: int) -> bool:
	for t: Array in list:
		if int(t[2]) == px and int(t[3]) == outline_px and String(t[1]).contains(text_part):
			return true
	return false


## 경지 오름이 튀는 동안(48 × 1~1.25) 그리는 크기는 모두 예열 목록에 있다 — 단위 크기(SteppedText)로 몇 개뿐.
func test_level_up_pop_sizes_are_warmed() -> void:
	var list := HeroBadge.warm_texts()
	var seen := {}
	for i in 40:
		var s := 1.0 + 0.25 * (i / 39.0)
		var px := SteppedText.base_px(int(48 * s))
		seen[px] = true
		assert_bool(_has(list, "경지 오름", px, 7)).override_failure_message("경지 오름 %d px 빠짐" % px).is_true()
	assert_int(seen.size()).is_less_equal(3)
	for i in 40:  # 경지 도장 수 (24 × 1~1.35, 테두리 없음)
		var px := SteppedText.base_px(int(24 * (1.0 + 0.35 * (i / 39.0))))
		assert_bool(_has(list, "7", px, 0)).override_failure_message("경지 수 %d px 빠짐" % px).is_true()


## 타 수 글씨는 1타부터 상한까지, 마무리 크기까지 모두 같은 테두리로 예열한다.
func test_combo_sizes_are_warmed() -> void:
	var d := load(ComboCounter.DATA_PATH) as ComboTextData
	var list := ComboCounter.warm_texts(d)
	for n in range(1, 40):
		var px := ComboCounter.size_for(n, false, d)
		assert_bool(_has(list, "타", px, d.outline_px)).override_failure_message("%d타 %d px 빠짐" % [n, px]).is_true()
	assert_bool(_has(list, "9", d.finish_size, d.outline_px)).is_true()


## 물결 제목은 모든 차례 낱말이 한 줄에, 피해 숫자는 세 크기 모두.
func test_wave_titles_and_numbers_are_warmed() -> void:
	var list := FxWarmup.warm_texts()
	var wd := WaveBannerData.default()
	for i in wd.ordinals.size():
		assert_bool(_has(list, wd.title_for(i), wd.title_size, 6)).is_true()
	var im := Feedback.feel_data().impact_data()
	for px in [im.number_size, im.number_size_big, im.number_size_heavy]:
		assert_bool(_has(list, "0123456789", px, im.number_outline)).override_failure_message("숫자 %d px 빠짐" % px).is_true()


## 예열 층이 목록을 실제로 그린다 (그리기 한 번 뒤 그 크기의 글자판이 생긴다).
func test_warm_layer_draws_texts_into_font_cache() -> void:
	var layer := FxWarmupLayer.new()
	layer.texts = [[UiStyle.TITLE_FONT, "경지", 97, 7]]
	add_child(layer)
	await get_tree().process_frame
	await get_tree().process_frame
	var ts := TextServerManager.get_primary_interface()
	var found := false
	for rid in (UiStyle.TITLE_FONT as Font).get_rids():
		for sz: Vector2i in ts.font_get_size_cache_list(rid):
			if sz.x == 97:
				found = true
	assert_bool(found).is_true()
	if is_instance_valid(layer):
		layer.queue_free()
