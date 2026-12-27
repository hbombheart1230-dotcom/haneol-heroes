extends GdUnitTestSuite
## 구루시마 사슬: 칠 곳 화살은 사슬 옆, 영웅 반대쪽에 선다 (33). 숨쉬던 고리는 털 화환으로 보여 뺐다.


func test_the_arrow_stands_across_the_chain_away_from_the_hero() -> void:
	for i in 24:
		var from := Vector2(300, 200)
		var at := from + Vector2.from_angle(TAU * i / 24.0) * 400.0
		for hero in [at + Vector2(150, 40), at + Vector2(-90, 130), at + Vector2(20, -160)] as Array[Vector2]:
			var out := PilsalChainView.across(from, at) * PilsalChainView.away_side(from, at, hero)
			assert_float(out.length()).is_equal_approx(1.0, 0.001)
			assert_float(out.dot((at - from).normalized())).is_equal_approx(0.0, 0.001)
			assert_float(out.dot(hero - at)).is_less_equal(0.001)


func test_a_chain_of_no_length_still_has_a_side() -> void:
	assert_vector(PilsalChainView.across(Vector2(5, 5), Vector2(5, 5))).is_equal(Vector2.RIGHT)
