extends GdUnitTestSuite
## 2·3장 읽힘 점검 뒤 값 (2026-12-04): 예고 배율은 묻히는 전장에만, 초충도 다른 폭 사마귀는 제 그림.


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _data(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func test_telegraph_mults_only_where_set() -> void:
	assert_float(_stage("tsushima_1419").telegraph_fill_mult).is_greater(1.0)
	assert_float(_stage("mukpodo_garden").telegraph_line_mult).is_greater(1.0)
	assert_float(_stage("hansan_1592").telegraph_fill_mult).is_equal(1.0)
	assert_float(_stage("hansan_1592").telegraph_line_mult).is_equal(1.0)


func test_mantis_boss_wears_its_own_sheet() -> void:
	var s := _data("chochungdo2_mantis").sprite_sheet
	for t in s.textures:
		assert_str(t.resource_path).contains("cc2_mantis/")
	assert_bool(s.has_anim("attack2")).is_true()
