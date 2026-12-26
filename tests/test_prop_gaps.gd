extends GdUnitTestSuite
## 전장에 놓인 물건 사이에 눈으로는 지나갈 듯한데 몸이 걸리는 틈(20~75px)이 없다 (32, 대마도 포구에서 봇이 1분 넘게 제자리걸음).
## 걸리면: 그려진 물건은 map_blockers 원을 그림 크기만큼 키워 맞붙이고 (0~44px은 test_map_pockets가 막는다), 표지·엄폐 돌은 자리를 옮겨 80px 넘게 벌린다.


func test_no_stage_has_a_gap_that_only_looks_passable() -> void:
	var arena: Arena = auto_free(Arena.new())
	add_child(arena)
	var bad: Array[String] = []
	var circles := 0
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null:
			continue
		for row in PropGaps.zones_of(st, arena):
			circles += (row["circles"] as Array).size()
			for g in PropGaps.gaps(row):
				bad.append(PropGaps.line(f.get_basename(), str(row["title"]), g))
	assert_int(circles).is_greater(100)  # 물건을 정말 훑었다
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()


## 훑는 법: 20~75만 걸리고, 붙은 것·넓은 것·걸을 곳 밖·다른 물건이 메운 틈은 걸리지 않는다.
func test_rule_catches_only_narrow_open_gaps() -> void:
	var sq := PackedVector2Array([Vector2(-500, -500), Vector2(500, -500), Vector2(500, 500), Vector2(-500, 500)])
	assert_int(_count(sq, [Vector3(0, 0, 50), Vector3(150, 0, 50)])).is_equal(1)
	assert_int(_count(sq, [Vector3(0, 0, 50), Vector3(115, 0, 50)])).is_equal(0)
	assert_int(_count(sq, [Vector3(0, 0, 50), Vector3(181, 0, 50)])).is_equal(0)
	assert_int(_count(sq, [Vector3(0, 600, 50), Vector3(150, 600, 50)])).is_equal(0)
	assert_int(_count(sq, [Vector3(0, 0, 50), Vector3(150, 0, 50), Vector3(75, 0, 30)])).is_equal(0)


func _count(poly: PackedVector2Array, list: Array[Vector3]) -> int:
	var circles: Array[Dictionary] = []
	for c in list:
		circles.append({"c": c, "from": ""})
	return PropGaps.gaps({"poly": poly, "circles": circles, "exits": PackedVector2Array()}).size()
