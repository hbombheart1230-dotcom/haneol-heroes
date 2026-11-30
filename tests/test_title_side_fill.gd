extends GdUnitTestSuite
## 입장 화면 양옆 (사용자 결정 가): 그림보다 넓은 화면(폴드 안쪽 1154×1280)만 흐린 같은 그림으로 채우고,
## 길쭉한 보통 폰(720×1280·S20 720×1600·폴드 바깥 720×1680)은 양옆이 없어 예전과 같다. 가운데 그림은 안 자른다.


func test_tall_phones_have_no_sides() -> void:
	var t: TitleScreen = auto_free(TitleScreen.new())
	for vp in [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1680)]:
		var r := t.art_rect(vp)
		assert_float(r.position.x).is_equal_approx(0.0, 0.5)
		assert_float(r.size.x).is_equal_approx(vp.x, 0.5)


func test_wide_screen_fills_sides_with_blurred_art() -> void:
	var t: TitleScreen = auto_free(TitleScreen.new())
	var vp := Vector2(1154, 1280)
	var r := t.art_rect(vp)
	assert_float(r.position.x).is_greater(100.0)  # 양옆 빈자리
	assert_float(r.size.y).is_equal_approx(vp.y, 0.5)  # 가운데 그림은 높이 맞춤, 안 자름
	var c := t.cover_rect(vp)
	assert_bool(c.encloses(Rect2(Vector2.ZERO, vp).grow(-0.5))).is_true()  # 흐린 배경이 화면을 다 덮음
	var b := t.side_texture()
	assert_object(b).is_not_null()
	assert_int(b.get_width()).is_less(TitleScreen.BG.get_width())
	assert_bool(t.side_tint.r < 1.0 and t.side_tint.r > 0.2).is_true()  # 어둡게, 검정은 아님
