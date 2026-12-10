extends GdUnitTestSuite
## 2·3장 여덟 전장 전장 끝 둑·앞 가림 (2026-12-04): 둑은 전장마다 그 땅 결 (같은 색 돌려쓰지 않음),
## 앞 가림은 흩뿌린 막히는 소품만 (지도에 막는 원이 없음 — props_only). 1장은 test_edge_props.

const STAGES := ["myeongnyang_1597", "noryang_1598", "silla_relief_400", "tsushima_1419", "yodong_402",
	"four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]


func test_each_stage_has_its_own_bank_look() -> void:
	var seen := {}
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_object(st.edge_bank).override_failure_message(id).is_not_null()
		assert_object(st.occluder).override_failure_message(id).is_not_null()
		var b := st.edge_bank
		var key := "%s|%s|%s|%d" % [b.back_color, b.front_color, b.shadow_color, b.blades]
		assert_bool(seen.has(key)).override_failure_message("%s 둑이 %s와 같음" % [id, seen.get(key, "")]).is_false()
		seen[key] = id


func test_arena_shows_bank_on_every_stage() -> void:
	for id in STAGES:
		var arena: Arena = auto_free(Arena.new())
		add_child(arena)
		arena.apply_theme(load("res://data/stages/%s.tres" % id) as StageTheme)
		assert_bool(arena.bank.visible).override_failure_message(id).is_true()
		assert_int(EdgeBank.edge_points(arena.bank.outline, arena.bank.data.tuft_spacing).size()).is_greater(20)
		arena.queue_free()


func test_behind_rule_and_outward_points() -> void:
	var d := PropOccluderData.new()
	assert_bool(PropOccluders.behind(Vector2(100, 250), Rect2(0, 0, 200, 300), 300.0, d)).is_true()
	assert_bool(PropOccluders.behind(Vector2(100, 320), Rect2(0, 0, 200, 300), 300.0, d)).is_false()
	var sq := PackedVector2Array([Vector2(-100, -100), Vector2(100, -100), Vector2(100, 100), Vector2(-100, 100)])
	for p in EdgeBank.edge_points(sq, 20.0):
		assert_float(((p[0] as Vector2) + (p[1] as Vector2) * 10.0).length()).is_greater((p[0] as Vector2).length())
