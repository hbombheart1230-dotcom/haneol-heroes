extends GdUnitTestSuite
## 가장자리 둑·큰 소품 앞 가림 (2026-12-03 초충도 시안 → 12-04 1장 네 전장). 막는 원·주머니는 test_map_pockets.

const STAGES := ["chochungdo", "gyeongbokgung_1433", "hansan_1592", "manchuria_395"]

const ST := "res://data/stages/chochungdo.tres"


func test_behind_only_above_base_and_near_box() -> void:
	var d := PropOccluderData.new()
	var box := Rect2(0, 0, 200, 300)
	assert_bool(PropOccluders.behind(Vector2(100, 250), box, 300.0, d)).is_true()
	assert_bool(PropOccluders.behind(Vector2(100, 320), box, 300.0, d)).is_false()  # 밑동 앞(아래)
	assert_bool(PropOccluders.behind(Vector2(400, 250), box, 300.0, d)).is_false()  # 옆으로 멀리
	assert_bool(PropOccluders.behind(Vector2(100, -200), box, 300.0, d)).is_false()  # 그림 위로 멀리


func test_edge_points_face_outward() -> void:
	var rect := PackedVector2Array([Vector2(-100, -100), Vector2(100, -100), Vector2(100, 100), Vector2(-100, 100)])
	for poly in [rect, _reversed(rect)]:
		var pts := EdgeBank.edge_points(poly, 20.0)
		assert_int(pts.size()).is_equal(40)
		for p in pts:
			var at: Vector2 = p[0]
			var out: Vector2 = p[1]
			assert_float((at + out * 10.0).length()).is_greater(at.length())


func test_arena_sets_up_bank_and_occluders_for_field() -> void:
	var arena: Arena = auto_free(Arena.new())
	add_child(arena)
	var st := load(ST) as StageTheme
	arena.apply_theme(st)
	assert_bool(arena.bank.visible).is_true()
	var occ := arena.occluders
	assert_bool(occ.is_physics_processing()).is_true()
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	occ.player = hero
	hero.global_position = Vector2(700, -100)  # 오이 시렁 밑동(104) 위 = 뒤
	for i in 20:
		await get_tree().physics_frame
	assert_int(occ.shown_count()).is_greater(0)
	hero.global_position = Vector2(0, 300)  # 빈 가운데
	for i in 20:
		await get_tree().physics_frame
	assert_int(occ.shown_count()).is_equal(0)


func test_every_chapter1_stage_has_bank_and_occluders_on_its_map() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_object(st.edge_bank).override_failure_message(id).is_not_null()
		assert_object(st.occluder).override_failure_message(id).is_not_null()
		assert_object(st.occluder.mask).override_failure_message(id).is_not_null()
		assert_bool(st.occluder.boxes.is_empty()).override_failure_message(id).is_false()
		var map := st.background_rect.grow(1.0)
		for b in st.occluder.boxes:  # 칸은 지도 안 (지도 그림을 오려 그린다), 밑동이 위끝보다 아래
			assert_bool(map.encloses(Rect2(b.x, b.y, b.z - b.x, b.w - b.y))).override_failure_message("%s %s" % [id, b]).is_true()
			assert_float(b.w).is_greater(b.y)


## 구역 그림 구역: 둑은 그 구역 걷는 영역을 따라 (구역 것 없으면 무대 것), 앞 가림은 구역 것만 (없으면 끔).
func test_zone_with_own_map_uses_zone_walk_area_for_bank() -> void:
	var arena: Arena = auto_free(Arena.new())
	add_child(arena)
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	arena.apply_theme(st)
	var z: ZoneData = st.zones[1]
	assert_str(z.background_path).is_not_empty()
	ZoneLook.apply(arena, z, st)
	assert_bool(arena.bank.visible).is_true()
	assert_that(arena.bank.outline).is_equal(z.walk_area)
	assert_bool(arena.occluders.is_physics_processing()).is_false()
	ZoneLook.apply(arena, st.zones[0], st)  # 무대 지도 구역으로 돌아오면 무대 것
	assert_that(arena.bank.outline).is_equal(st.walk_area)
	assert_bool(arena.occluders.is_physics_processing()).is_true()


func _reversed(p: PackedVector2Array) -> PackedVector2Array:
	var r := p.duplicate()
	r.reverse()
	return r
