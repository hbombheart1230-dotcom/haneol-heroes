extends GdUnitTestSuite
## 구역 표지 (ZoneLandmarkData, 2026-12-07 2장 차별화 ②) 지킴이:
## 1) 열두 전장 모든 구역 표지의 막는 원이 걸을 곳 안에 있고, 들어오는 자리·나가는 자리·우두머리 자리를 막지 않으며,
##    걸을 곳이 표지 때문에 두 동강 나지 않는다 (칸 채우기로 이어짐 확인). 그림이 있다.
## 2) 실제 Arena에 넣으면 막는 원이 장애물에 들어가고, 구역이 바뀌면 그 구역 표지로 바뀐다.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "yodong_402",
	"tsushima_1419", "chochungdo2_garden", "noryang_1598", "silla_relief_400", "four_garrisons_1443", "mukpodo_garden"]
const KEEP_CLEAR := 160.0  # 들어오는·나가는·우두머리 자리에서 막는 원 가장자리까지 (몸 + 내닫기 여유)
const CELL := 40.0


func _walk(z: ZoneData, st: StageTheme) -> PackedVector2Array:
	return z.walk_area if z.walk_area.size() >= 3 else st.walk_area


func test_landmarks_stay_inside_and_keep_paths_open() -> void:
	var seen := 0
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		for zi in st.zones.size():
			var z: ZoneData = st.zones[zi]
			if z.landmarks.is_empty():
				continue
			var poly := _walk(z, st)
			var circles := ZoneLandmarkData.all_blockers(z.landmarks)
			var tag := "%s 구역 %d" % [id, zi + 1]
			for l in z.landmarks:
				seen += 1
				assert_object(l.texture).override_failure_message(tag + ": 표지 그림 없음").is_not_null()
				assert_bool(WalkArea.contains(poly, l.position)).override_failure_message(tag + ": 표지 밑동이 걸을 곳 밖").is_true()
			var keep: Array[Vector2] = [z.entry]
			for p in z.exits:
				keep.append(p)
			if z.has_boss_at:
				keep.append(z.boss_at)
			for c in circles:
				assert_bool(WalkArea.contains(poly, Vector2(c.x, c.y))).override_failure_message(tag + ": 막는 원 중심이 걸을 곳 밖").is_true()
				for p in keep:
					assert_float(p.distance_to(Vector2(c.x, c.y)) - c.z).override_failure_message(
						"%s: %s 자리를 막음" % [tag, p]).is_greater(KEEP_CLEAR)
			assert_bool(_still_connected(poly, circles, z.entry)).override_failure_message(tag + ": 표지가 걸을 곳을 끊음").is_true()
	# 데이터가 하나도 없으면 이 시험은 아무것도 지키지 않으므로, 첫 표지(대마도 포구)가 있는지도 본다.
	assert_int(seen).is_greater(0)


## 걸을 곳 칸 중 막는 원 밖인 칸이 들어오는 자리에서 모두 닿는가 (4방향 칸 채우기).
func _still_connected(poly: PackedVector2Array, circles: PackedVector3Array, start: Vector2) -> bool:
	var box := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		box = box.expand(v)
	var open := {}
	var x := box.position.x
	while x <= box.end.x:
		var y := box.position.y
		while y <= box.end.y:
			var p := Vector2(x, y)
			if WalkArea.contains(poly, p) and not _in_circles(p, circles):
				open[Vector2i(roundi((x - box.position.x) / CELL), roundi((y - box.position.y) / CELL))] = true
			y += CELL
		x += CELL
	var s := Vector2i(roundi((start.x - box.position.x) / CELL), roundi((start.y - box.position.y) / CELL))
	var best := s
	for k: Vector2i in open:  # 들어오는 자리가 칸 사이에 있으면 가장 가까운 열린 칸에서 시작
		if Vector2(k - s).length() < Vector2(best - s).length() or not open.has(best):
			best = k
	var seen := {best: true}
	var stack: Array[Vector2i] = [best]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if open.has(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen.size() == open.size()


func _in_circles(p: Vector2, circles: PackedVector3Array) -> bool:
	for c in circles:
		if p.distance_to(Vector2(c.x, c.y)) < c.z:
			return true
	return false


func test_arena_builds_and_swaps_landmarks() -> void:
	var st := load("res://data/stages/tsushima_1419.tres") as StageTheme
	var arena := auto_free(Arena.new()) as Arena
	add_child(arena)
	arena.apply_theme(st)
	var want := ZoneLandmarkData.all_blockers(st.zones[0].landmarks)
	assert_int(want.size()).is_greater(0)
	for c in want:
		assert_bool(arena.obstacles.circles.has(c)).override_failure_message("첫 구역 표지 막는 원이 장애물에 없음").is_true()
	assert_int(arena.landmarks.items.size()).is_equal(st.zones[0].landmarks.size())
	for l in st.zones[0].landmarks:  # 영웅이 표지 뒤에 서면 반투명으로 다시 그릴 칸 (리뷰 12-07: 영웅이 배 위에 그려지던 것)
		assert_bool(arena.occluders._boxes.has(l.rect())).override_failure_message("표지 앞 가림 칸이 없음").is_true()
	ZoneLook.apply(arena, st.zones[1], st)  # 다음 구역: 그 구역 표지로 (지금은 없음)
	assert_int(arena.landmarks.items.size()).is_equal(st.zones[1].landmarks.size())
	for c in want:
		assert_bool(arena.obstacles.circles.has(c)).override_failure_message("지난 구역 표지 막는 원이 남음").is_false()
