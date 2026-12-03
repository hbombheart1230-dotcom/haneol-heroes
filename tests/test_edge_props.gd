extends GdUnitTestSuite
## 가장자리 둑·큰 소품 앞 가림 (2026-12-03 초충도 수박밭 시안). 막는 원·주머니는 test_map_pockets.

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


func _reversed(p: PackedVector2Array) -> PackedVector2Array:
	var r := p.duplicate()
	r.reverse()
	return r
