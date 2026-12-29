extends GdUnitTestSuite
## 걸을 수 있는 곳 (StageTheme.walk_area, WalkArea): 영웅·적·등장 자리가 배 밖·지붕 위로 나가지 않는다.
## 사용자 9e19cfb: "배경에 갈 수 없는 곳을 영웅이나 몹이 갈 수 있다. 배 밖으로."

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
const SQUARE := [Vector2(0, 0), Vector2(100, 0), Vector2(100, 100), Vector2(0, 100)]


func _sq() -> PackedVector2Array:
	return PackedVector2Array(SQUARE)


func test_inside_point_is_unchanged_and_empty_area_does_nothing() -> void:
	assert_vector(WalkArea.clamp_point(_sq(), Vector2(40, 60))).is_equal(Vector2(40, 60))
	assert_vector(WalkArea.clamp_point(PackedVector2Array(), Vector2(-500, 9))).is_equal(Vector2(-500, 9))


func test_outside_point_comes_back_and_keeps_the_slide_along_the_edge() -> void:
	var p := WalkArea.clamp_point(_sq(), Vector2(130, 40))
	assert_bool(WalkArea.contains(_sq(), p)).is_true()
	assert_float(p.y).is_equal_approx(40.0, 1.0)  # 벽을 따라가는 성분은 남는다 (미끄러짐)
	assert_float(p.x).is_equal_approx(100.0, 1.0)


func test_every_stage_has_a_walk_area_inside_its_map() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_int(st.walk_area.size()).override_failure_message(id).is_greater_equal(4)
		for v in st.walk_area:
			assert_bool(st.background_rect.has_point(v)).override_failure_message("%s %s" % [id, v]).is_true()


func test_hansan_water_is_outside_and_deck_is_inside() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	for water in [Vector2(-860, -1300), Vector2(860, -1300), Vector2(-1050, 0), Vector2(1050, 0), Vector2(-860, 1300), Vector2(0, 1500)]:
		assert_bool(WalkArea.contains(st.walk_area, water)).override_failure_message(str(water)).is_false()
	for deck in [Vector2.ZERO, Vector2(0, -1200), Vector2(900, 300), Vector2(-900, 300), Vector2(0, 1250)]:
		assert_bool(WalkArea.contains(st.walk_area, deck)).override_failure_message(str(deck)).is_true()


func test_gyeongbok_roof_corner_is_outside() -> void:
	var st := load("res://data/stages/gyeongbokgung_1433.tres") as StageTheme
	assert_bool(WalkArea.contains(st.walk_area, Vector2(850, 1200))).is_false()
	assert_bool(WalkArea.contains(st.walk_area, Vector2(700, 1200))).is_true()


func test_spawner_points_and_knocked_enemy_stay_inside() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.walk_area = st.walk_area
	add_child(sp)
	for at in [Vector2(-1100, -1700), Vector2(1200, 0), Vector2(0, 1600)]:
		assert_bool(WalkArea.contains(st.walk_area, sp.bounded(at))).override_failure_message(str(at)).is_true()
	var e := Node2D.new()
	sp.add_child(e)
	e.global_position = Vector2(-1080, 200)  # 넉백으로 물 위
	WalkArea.keep_enemy(e)
	assert_bool(WalkArea.contains(st.walk_area, e.global_position)).is_true()


## 사용자 12-26 "막 차원이동하더라": 엔진 판정(먼 점까지 그은 선이 경계와 만난 수)은 그 선이 꼭짓점을 스치면 한가운데 점도 밖이라 하고,
## clamp_point가 몇백 px 떨어진 경계로 옮겼다. 걸을 곳이 있는 모든 전장·구역에서, 꼭짓점을 스치는 선 위의 안쪽 점은 제자리에 있어야 한다.
func test_point_in_line_with_a_corner_is_not_thrown_to_the_edge() -> void:
	var polys := 0
	var tried := 0
	var engine_wrong := 0
	for file in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + file) as StageTheme if file.ends_with(".tres") else null
		if st == null:
			continue
		var list: Array[PackedVector2Array] = [st.walk_area]
		for z in st.zones:
			list.append(z.walk_area)
		for poly in list:
			if poly.size() < 3:
				continue
			polys += 1
			var thrown := 0
			for v in poly:
				var back := (v - _far(poly)).normalized()
				for i in 80:
					var p := v + back * (20.0 + 37.0 * i)
					if not _deep(poly, p, 12.0):
						continue
					tried += 1
					engine_wrong += int(not Geometry2D.is_point_in_polygon(p, poly))
					thrown += int(WalkArea.clamp_point(poly, p) != p)
			assert_int(thrown).override_failure_message("%s: 안쪽 점 %d개가 옮겨짐" % [file, thrown]).is_equal(0)
	print("[walk] 다각형 %d, 꼭짓점 선 위 안쪽 점 %d, 엔진이 밖이라 한 점 %d" % [polys, tried, engine_wrong])
	assert_int(polys).is_greater_equal(37)
	assert_int(tried).is_greater(2000)


## 4군 여진 마을의 기록 때 (31) 다각형: 선을 당기면 (37) 엔진이 긋는 선이 달라져 그 자리가 다시 나지 않으므로 그대로 적어 둔다.
const GARRISON_31 := [Vector2(-182, -1003), Vector2(237, -1003), Vector2(281, -1114), Vector2(546, -915), Vector2(634, -695), Vector2(722, -298), Vector2(766, 143), Vector2(700, 584), Vector2(546, 870), Vector2(281, 1069), Vector2(105, 1355), Vector2(-248, 1355), Vector2(-336, 1091), Vector2(-557, 892), Vector2(-711, 540), Vector2(-755, 143), Vector2(-689, -254), Vector2(-513, -607), Vector2(-380, -871)]


## 기록에 잡힌 두 자리 (30 만주 벌판 402px, 31 4군 6진 214px; 기록은 1px 반올림이라 스친 꼭짓점 선 위의 가장 가까운 점).
func test_the_two_recorded_jumps_stay_in_place() -> void:
	for c in [["manchuria_395", Vector2(-127.3, 394.7)], ["four_garrisons_1443", Vector2(-44.1, 1132.9)]]:
		var st := load("res://data/stages/%s.tres" % c[0]) as StageTheme
		var hits := 0
		var polys: Array = st.zones.map(func(z: ZoneData) -> PackedVector2Array: return z.walk_area)
		if c[0] == "four_garrisons_1443":
			polys.append(PackedVector2Array(GARRISON_31))
		for poly: PackedVector2Array in polys:
			if poly.size() < 3:
				continue
			for v in poly:
				var p := Geometry2D.get_closest_point_to_segment_uncapped(c[1], v, _far(poly))
				if p.distance_to(c[1]) > 2.0 or not _deep(poly, p, 100.0):
					continue
				hits += 1
				assert_vector(WalkArea.clamp_point(poly, p)).is_equal(p)
		assert_int(hits).override_failure_message(str(c)).is_greater_equal(1)


## 엔진이 선을 긋는 먼 점 (Geometry2D::is_point_in_polygon, 4.7).
func _far(poly: PackedVector2Array) -> Vector2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		box = box.expand(v)
	return box.end + box.size * Vector2(1.221313, 1.512312)


## 안쪽으로 r px 넘게 들어와 있는지 (엔진 판정을 쓰지 않는다: 감긴 각의 합).
func _deep(poly: PackedVector2Array, p: Vector2, r: float) -> bool:
	var turn := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < r:
			return false
		turn += (a - p).angle_to(b - p)
	return absf(turn) > PI


func test_outside_points_in_line_with_corners_still_come_back() -> void:
	for at in [Vector2(-50, 50), Vector2(-50, 0), Vector2(-50, 100), Vector2(50, -40), Vector2(150, 150), Vector2(-30, -30)]:
		assert_bool(WalkArea.contains(_sq(), at)).override_failure_message(str(at)).is_false()
	var tip := PackedVector2Array([Vector2(0, 0), Vector2(100, 50), Vector2(0, 100)])  # 꼭짓점과 같은 높이의 밖 (꼭짓점을 두 번 세면 안이 된다)
	assert_bool(WalkArea.contains(tip, Vector2(-50, 50))).is_false()
	assert_bool(WalkArea.contains(tip, Vector2(50, 50))).is_true()
