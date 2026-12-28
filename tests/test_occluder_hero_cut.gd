extends GdUnitTestSuite
## 앞 가림은 소품 칸 가운데 영웅 발치만 다시 그린다 (12-08 메인: 소품 칸 전체를 덧그려 그 자리 우두머리 다리가 흐려짐).
## 37: 그 자리도 네모로 잘리지 않고 번져 사라진다, 윗몸은 덮지 않는다.


func test_hero_rect_sits_on_the_feet() -> void:
	var d := PropOccluderData.new()
	var r := PropOccluders.hero_rect(Vector2(100, 500), d)
	assert_float(r.end.y).is_equal_approx(500.0 + d.foot_pad, 0.01)
	assert_float(r.position.y).is_equal_approx(500.0 - d.cover_height, 0.01)
	assert_float(r.get_center().x).is_equal_approx(100.0, 0.01)


func test_cover_fades_to_nothing_before_the_rect_ends() -> void:
	var d := PropOccluderData.new()
	var foot := Vector2(300, 250)
	var box := Rect2(0, 0, 600, 400)
	var r := PropOccluders.hero_rect(foot, d)
	assert_float(PropOccluders.cover(r.get_center(), foot, box, d)).is_equal(1.0)
	for i in 41:  # 네 변 어디에도 남은 짙기가 없다 = 네모 테두리가 없다
		var k := i / 40.0
		for p: Vector2 in [Vector2(lerpf(r.position.x, r.end.x, k), r.position.y), Vector2(lerpf(r.position.x, r.end.x, k), r.end.y),
				Vector2(r.position.x, lerpf(r.position.y, r.end.y, k)), Vector2(r.end.x, lerpf(r.position.y, r.end.y, k))]:
			assert_float(PropOccluders.cover(p, foot, box, d)).is_equal(0.0)


func test_cover_fades_at_the_prop_box_edge() -> void:
	var d := PropOccluderData.new()
	var foot := Vector2(300, 250)
	assert_float(PropOccluders.cover(Vector2(300, 225), foot, Rect2(300, 0, 300, 400), d)).is_equal(0.0)
	assert_float(PropOccluders.cover(Vector2(306, 225), foot, Rect2(300, 0, 300, 400), d)).is_between(0.2, 0.8)


func test_upper_body_stays_clear() -> void:
	var d := PropOccluderData.new()
	var foot := Vector2(300, 250)
	for y: float in [d.hero_height, d.hero_height * 0.8, d.hero_height * 0.62]:
		assert_float(PropOccluders.cover(foot - Vector2(0, y), foot, Rect2(0, 0, 600, 400), d)).is_equal(0.0)


func test_enemy_beside_the_hero_is_not_covered() -> void:
	# 소품 칸 왼쪽 끝에 영웅, 오른쪽 끝에 우두머리
	var d := PropOccluderData.new()
	assert_float(PropOccluders.cover(Vector2(480, 250), Vector2(80, 280), Rect2(0, 0, 600, 300), d)).is_equal(0.0)
	assert_float(PropOccluders.cover(Vector2(80, 254), Vector2(80, 280), Rect2(0, 0, 600, 300), d)).is_greater(0.8)
