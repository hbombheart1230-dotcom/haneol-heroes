extends GdUnitTestSuite
## 명량 소품 (2026-12-04): 지도 3장에서 오려 낸 것만 쓰고(한산 배 소품 아님), 흩뿌린 큰 소품의 막는 원이
## 벽 옆 주머니·원 사이 틈(영웅 지름 44보다 좁은 틈)을 만들지 않는다. 규칙은 tools/audit/pocket_scan.py와 같다
## (쐐기: 벽을 넘는 원의 가운데는 벽 밖 (r+22)·sin22° 넘게). 1구역만 소품을 둔다 (2·3구역은 지도 그림).

const STAGE := preload("res://data/stages/myeongnyang_1597.tres")
const ARENA := Rect2(-900, -1400, 1800, 2800)  # main.tscn Arena
const HERO_R := 22.0


func _items() -> Array:
	return StageProps.scatter(STAGE, ARENA.grow(-STAGE.prop_inset))


func test_props_are_myeongnyang_cutouts() -> void:
	assert_int(STAGE.prop_textures.size()).is_greater_equal(4)
	for t in STAGE.prop_textures:
		assert_str(t.resource_path).contains("/props/myeongnyang/")
	assert_int(_items().filter(func(it: Array) -> bool: return it[1] == 2).size()).is_greater(3)
	assert_bool(STAGE.zones[1].props).is_false()
	assert_bool(STAGE.zones[2].props).is_false()


func test_scattered_blockers_make_no_pockets() -> void:
	var circles := Obstacles.from_props(_items(), STAGE)
	var poly := STAGE.walk_area
	var bad: Array[String] = []
	for i in circles.size():
		var c := circles[i]
		var p := Vector2(c.x, c.y)
		var d := INF
		for k in poly.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[k - 1], poly[k])))
		if not Geometry2D.is_point_in_polygon(p, poly):
			d = -d
		var gap := d - c.z
		if gap > 0.0 and gap < HERO_R * 2.0:
			bad.append("벽 주머니 %s 틈 %.0f" % [c, gap])
		elif gap <= 0.0 and -d < (c.z + HERO_R) * sin(deg_to_rad(22.0)):
			bad.append("벽 쐐기 %s" % c)
		for j in range(i + 1, circles.size()):
			var g := p.distance_to(Vector2(circles[j].x, circles[j].y)) - c.z - circles[j].z
			if g >= 0.0 and g < HERO_R * 2.0:
				bad.append("원 사이 주머니 %s %s 틈 %.0f" % [c, circles[j], g])
		assert_float(p.distance_to(STAGE.zones[0].entry)).override_failure_message("들어서는 자리 위 %s" % c).is_greater(c.z + HERO_R)
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()
