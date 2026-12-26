extends GdUnitTestSuite
## 필살 범위의 안팎 (PilsalShape.inside, 12-26): 엔진의 is_point_in_polygon은 점에서 먼 점까지 그은 선이 꼭짓점을 스치면 거꾸로 답한다
## (WalkArea.crossed 설명). 안전한 자리에서 맞지도, 위험한 자리에서 빗나가지도 않아야 한다.


func test_points_in_line_with_corners_are_judged_right() -> void:
	var tried := 0
	var engine_wrong := 0
	for path: String in load("res://tests/test_pilsal_shape.gd").FRAMES:
		var f := load(path) as BossFrameData
		var kind := f.pilsal_range_kind
		var bad := 0
		for turn in 5:
			var dir := Vector2.UP.rotated(turn * 1.1)
			var zones := PilsalShape.zones(kind, Vector2.ZERO, dir, f.pilsal_range_exit, PilsalShape.FAR, f.pilsal_range_size)
			for z in zones:
				var box := Rect2(z[0], Vector2.ZERO)
				for v in z:
					box = box.expand(v)
				var far := box.end + box.size * Vector2(1.221313, 1.512312)
				for v in z:
					var near := Geometry2D.get_closest_point_to_segment_uncapped(Vector2.ZERO, v, far)
					for i in 21:
						var p := near + (v - far).normalized() * (i - 10) * 60.0
						if p.length() > 700.0 or not zones.all(func(q: PackedVector2Array) -> bool: return _clear(q, p)):
							continue
						tried += 1
						var want := zones.any(func(q: PackedVector2Array) -> bool: return _in(q, p))
						bad += int(PilsalShape.inside(kind, Vector2.ZERO, dir, f.pilsal_range_exit, p, f.pilsal_range_size) != want)
						engine_wrong += int(zones.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q)) != want)
		assert_int(bad).override_failure_message("%s: 거꾸로 답한 점 %d" % [path, bad]).is_equal(0)
	print("[walk] 필살 꼭짓점 선 위 점 %d, 엔진이 거꾸로 답한 점 %d" % [tried, engine_wrong])
	assert_int(tried).is_greater(300)
	assert_int(engine_wrong).is_greater(0)  # 시험이 그 까닭을 정말 건드리는지


## 변에서 3px 넘게 떨어졌나.
func _clear(q: PackedVector2Array, p: Vector2) -> bool:
	for i in q.size():
		if Geometry2D.get_closest_point_to_segment(p, q[i], q[(i + 1) % q.size()]).distance_to(p) < 3.0:
			return false
	return true


## 안쪽인가 (감긴 각의 합: 어느 판정도 쓰지 않는다).
func _in(q: PackedVector2Array, p: Vector2) -> bool:
	var turn := 0.0
	for i in q.size():
		turn += (q[i] - p).angle_to(q[(i + 1) % q.size()] - p)
	return absf(turn) > PI
