extends GdUnitTestSuite
## 명량 전장 초안 (2026-12-03): 한산 구조·수치 그대로 (구역 셋 · 물결 여섯 · 대형 자리), 적만 명량 명단.
## 아직 게임에 잇지 않았다 (main.tscn stages에 없음): 그림을 굽고 사용자 확인 뒤에 잇는다.

const MYEONG := "res://data/stages/myeongnyang_1597.tres"
const HANSAN := "res://data/stages/hansan_1592.tres"
const MIDS := [&"myeong_inferno", &"myeong_shadow", &"myeong_ronin"]


func _st(path: String) -> StageTheme:
	return load(path) as StageTheme


func test_not_connected_to_the_game_yet() -> void:
	assert_str(FileAccess.get_file_as_string("res://scenes/main.tscn")).not_contains("myeongnyang_1597.tres")


func test_waves_follow_hansan_shape() -> void:
	var m := _st(MYEONG)
	var h := _st(HANSAN)
	assert_str(String(m.id)).is_equal("myeongnyang_1597")
	assert_int(m.waves.waves.size()).is_equal(h.waves.waves.size())
	for i in m.waves.waves.size():
		var a := m.waves.waves[i]
		var b := h.waves.waves[i]
		var where := "w%d" % (i + 1)
		assert_int(a.enemies.size()).override_failure_message(where).is_equal(b.enemies.size())
		assert_int(a.max_alive).override_failure_message(where).is_equal(b.max_alive)
		assert_int(a.formations.size()).override_failure_message(where).is_equal(b.formations.size())
		assert_array(a.formation_after).override_failure_message(where).is_equal(b.formation_after)
		for k in a.enemies.size():  # 같은 자리에 같은 체력·경험치 (수치는 한산 기준)
			assert_int(a.enemies[k].max_hp).override_failure_message(where).is_equal(b.enemies[k].max_hp)
			assert_int(a.enemies[k].xp).override_failure_message(where).is_equal(b.enemies[k].xp)


func test_three_new_mid_bosses_and_a_new_boss() -> void:
	var m := _st(MYEONG)
	var ids := []
	for e: EnemyData in m.waves.waves[2].elite_group:
		ids.append(e.id)
		assert_bool(e.is_elite).is_true()
	assert_array(ids).is_equal(MIDS)
	assert_str(String(m.elite.id)).is_equal("myeong_inferno")
	assert_str(String(m.boss.id)).is_equal("myeong_kurushima")
	assert_bool(m.boss.is_boss).is_true()
	assert_str(m.boss.display_name).contains("구루시마 미치후사")
	assert_int(m.boss.max_hp).is_equal(_st(HANSAN).boss.max_hp)


func test_zones_places_are_walkable_and_pictures_exist() -> void:
	var m := _st(MYEONG)
	assert_int(m.zones.size()).is_equal(3)
	var waves := 0
	for z: ZoneData in m.zones:
		waves += z.waves
		var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else m.walk_area
		var bg := z.background_path if z.background_path != "" else m.background_path
		assert_bool(ResourceLoader.exists(bg)).override_failure_message(bg).is_true()
		assert_bool(Geometry2D.is_point_in_polygon(z.entry, area)).override_failure_message(z.title + " entry").is_true()
		if z.has_boss_at:
			assert_bool(Geometry2D.is_point_in_polygon(z.boss_at, area)).override_failure_message(z.title + " boss_at").is_true()
		assert_int(z.hazards.size()).override_failure_message(z.title).is_greater(0)
		for h: StageHazardData in z.hazards:
			for p in h.places():
				assert_bool(Geometry2D.is_point_in_polygon(Vector2(p.x, p.y), area)).override_failure_message("%s %s" % [z.title, p]).is_true()
	assert_int(waves).is_equal(m.waves.waves.size())
