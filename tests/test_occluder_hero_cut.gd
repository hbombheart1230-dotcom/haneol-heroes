extends GdUnitTestSuite
## 앞 가림은 소품 칸 가운데 영웅 둘레만 다시 그린다 (12-08 메인: 소품 칸 전체를 덧그려 그 자리 우두머리 다리가 흐려짐).


func test_hero_rect_sits_on_the_feet() -> void:
	var d := PropOccluderData.new()
	var r := PropOccluders.hero_rect(Vector2(100, 500), d)
	assert_float(r.end.y).is_equal_approx(500.0 + d.foot_pad, 0.01)
	assert_float(r.position.y).is_equal_approx(500.0 - d.hero_height - d.head_pad, 0.01)
	assert_float(r.get_center().x).is_equal_approx(100.0, 0.01)


func test_cut_keeps_only_the_hero_part_of_the_prop() -> void:
	var box := Rect2(0, 0, 400, 200)
	var c := PropOccluders.cut(box, Rect2(100, 50, 100, 300), Vector2(800, 400))
	assert_object(c[0]).is_equal(Rect2(100, 50, 100, 150))  # 칸 밖(아래)은 잘림
	assert_object(c[1]).is_equal(Rect2(200, 100, 200, 300))  # 그림은 칸 두 배 크기 → 원본 칸도 두 배


func test_cut_is_empty_when_the_hero_is_away() -> void:
	var c := PropOccluders.cut(Rect2(0, 0, 400, 200), Rect2(900, 0, 100, 100), Vector2(400, 200))
	assert_bool(c[0].has_area()).is_false()


func test_enemy_beside_the_hero_is_outside_the_cut() -> void:
	# 소품 칸 왼쪽 끝에 영웅, 오른쪽 끝에 우두머리: 우두머리 자리는 다시 그리는 곳 밖
	var d := PropOccluderData.new()
	var box := Rect2(0, 0, 600, 300)
	var c := PropOccluders.cut(box, PropOccluders.hero_rect(Vector2(80, 280), d), Vector2(600, 300))
	assert_bool(c[0].has_point(Vector2(480, 250))).is_false()
	assert_bool(c[0].has_point(Vector2(80, 230))).is_true()
