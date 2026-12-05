extends GdUnitTestSuite
## 원이 빠졌을 때 둘레만 고친 주머니 지도(ReachFieldEdit.without)는 처음부터 다시 만든 지도와 칸마다 같다. 끊김 12-04.

const RECT := Rect2(-900, -1400, 1800, 2800)


func _stages() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://data/stages"):
		if f.ends_with(".tres"):
			var st := load("res://data/stages/" + f) as StageTheme
			if st and st.walk_area.size() >= 3 and not st.map_blockers.is_empty():
				out.append(st)
	return out


func _without(list: PackedVector3Array, c: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var gone := false
	for x in list:
		if not gone and x.is_equal_approx(c):
			gone = true
			continue
		out.append(x)
	return out


## 전장마다 막는 원을 하나씩 빼 본다 (경복궁 엄폐 기둥 깨짐과 같은 일).
func test_removing_each_circle_matches_a_full_rebuild() -> void:
	var r := Enemy.ai_data().pocket_hero_r
	var edited := 0
	for st: StageTheme in _stages():
		var full := ReachField.build(st.map_blockers, st.walk_area, RECT, r)
		for c in st.map_blockers:
			var g := ReachFieldEdit.without(full, c)
			if g == null:
				continue
			var want := ReachField.build(_without(st.map_blockers, c), st.walk_area, RECT, r)
			assert_that(g._main).override_failure_message("%s %s" % [st.resource_path, c]).is_equal(want._main)
			assert_that(g._reach).override_failure_message("%s %s" % [st.resource_path, c]).is_equal(want._reach)
			edited += 1
	assert_int(edited).is_greater(20)


## 여러 개를 차례로 빼도 같다.
func test_chain_of_removals_matches_a_full_rebuild() -> void:
	var r := Enemy.ai_data().pocket_hero_r
	for st: StageTheme in _stages():
		var circles := st.map_blockers.duplicate()
		var g := ReachField.build(circles, st.walk_area, RECT, r)
		for k in mini(4, circles.size()):
			var c := circles[circles.size() / 2]
			circles = _without(circles, c)
			var next := ReachFieldEdit.without(g, c)
			g = next if next else ReachField.build(circles, st.walk_area, RECT, r)
		var want := ReachField.build(circles, st.walk_area, RECT, r)
		assert_that(g._main).override_failure_message(st.resource_path).is_equal(want._main)
		assert_that(g._reach).override_failure_message(st.resource_path).is_equal(want._reach)


## 없는 원을 빼면 고치지 않는다 (null).
func test_unknown_circle_returns_null() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var full := ReachField.build(st.map_blockers, st.walk_area, RECT, Enemy.ai_data().pocket_hero_r)
	assert_object(ReachFieldEdit.without(full, Vector3(12345, 0, 3))).is_null()


## 기둥이 깨지면(원 빼기) 생성기는 일꾼 만들기를 기다리지 않고 바로 고친 지도를 쓴다.
func test_pillar_break_edits_without_a_rebuild() -> void:
	var st := load("res://data/stages/gyeongbokgung_1433.tres") as StageTheme
	var obs: Obstacles = auto_free(Obstacles.new())
	add_child(obs)
	obs.build(st.map_blockers)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.walk_area = st.walk_area
	sp.pockets.obstacles = obs
	sp.pockets.field()
	obs.remove_circle(obs.circles[0])
	var f := sp.pockets.field()
	assert_int(sp.pockets._task).is_equal(-1)
	var want := ReachField.build(obs.circles, st.walk_area, sp.arena_rect, Enemy.ai_data().pocket_hero_r)
	assert_that(f._reach).is_equal(want._reach)
	await get_tree().process_frame  # 틀 끝 prepare도 고친 지도가 맞으니 새로 걸지 않는다
	assert_int(sp.pockets._task).is_equal(-1)
