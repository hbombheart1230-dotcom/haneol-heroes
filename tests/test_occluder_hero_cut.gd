extends GdUnitTestSuite
## 앞 가림은 소품 칸 가운데 영웅 발치만 다시 그린다 (12-08 메인: 소품 칸 전체를 덧그려 그 자리 우두머리 다리가 흐려짐).
## 37: 그 자리도 네모로 잘리지 않고 번져 사라진다, 윗몸은 덮지 않는다.


func test_hero_rect_sits_on_the_feet() -> void:
	var d := PropOccluderData.new()
	var r := PropOccluders.hero_rect(Vector2(100, 500), d)
	assert_float(r.end.y).is_equal_approx(500.0 + d.foot_pad, 0.01)
	assert_float(r.position.y).is_equal_approx(500.0 - d.cover_height, 0.01)
	assert_float(r.get_center().x).is_equal_approx(100.0, 0.01)


func test_blot_fades_to_nothing_before_the_rect_ends() -> void:
	assert_float(PropOccluders.blot(Vector2.ZERO)).is_equal(1.0)
	for i in 41:  # 네 변 어디에도 남은 짙기가 없다 = 네모 테두리가 없다
		var k := i / 20.0 - 1.0
		for q: Vector2 in [Vector2(k, -1), Vector2(k, 1), Vector2(-1, k), Vector2(1, k)]:
			assert_float(PropOccluders.blot(q)).is_equal(0.0)


func test_prop_edge_fades_inside_and_map_edge_outside() -> void:
	var box := Rect2(0, 0, 200, 200)
	assert_float(PropOccluders.edge(Vector2(0, 100), box, 12.0, false)).is_equal(0.0)
	assert_float(PropOccluders.edge(Vector2(12, 100), box, 12.0, false)).is_equal(1.0)
	assert_float(PropOccluders.edge(Vector2(0, 100), box, 12.0, true)).is_equal(1.0)  # 붙은 지도 칸 사이가 비지 않는다
	assert_float(PropOccluders.edge(Vector2(-12, 100), box, 12.0, true)).is_equal(0.0)


func test_face_and_neighbours_stay_clear() -> void:
	var d := PropOccluderData.new()
	var foot := Vector2(300, 250)
	var r := PropOccluders.hero_rect(foot, d)
	var at := func(p: Vector2) -> float: return PropOccluders.blot((p - r.get_center()) / (r.size * 0.5)) if r.has_point(p) else 0.0
	assert_float(at.call(foot - Vector2(0, 20))).is_greater(0.9)  # 다리
	assert_float(at.call(foot - Vector2(0, d.hero_height * 0.5))).is_less(0.1)  # 가슴부터는 또렷
	assert_float(at.call(foot + Vector2(55, -20))).is_less(0.1)  # 바로 옆 적


func test_mesh_is_whole() -> void:
	PropOccluders.CutLayer._tris.clear()
	PropOccluders.CutLayer._at.clear()
	PropOccluders.CutLayer._ink.clear()
	PropOccluders.CutLayer._mesh()
	var n := PropOccluders.CutLayer.GRID
	assert_int(PropOccluders.CutLayer._at.size()).is_equal((n + 1) * (n + 1))
	assert_int(PropOccluders.CutLayer._tris.size()).is_equal(n * n * 6)
	var area := 0.0
	for t in range(0, PropOccluders.CutLayer._tris.size(), 3):
		var a := PropOccluders.CutLayer._at[PropOccluders.CutLayer._tris[t]]
		var b := PropOccluders.CutLayer._at[PropOccluders.CutLayer._tris[t + 1]]
		var c := PropOccluders.CutLayer._at[PropOccluders.CutLayer._tris[t + 2]]
		area += absf((b - a).cross(c - a)) * 0.5
	assert_float(area).is_equal_approx(1.0, 0.0001)  # 빈 칸도 겹친 칸도 없다
