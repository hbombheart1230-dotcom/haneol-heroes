extends GdUnitTestSuite
## 카메라 한계 HUD 여백 (CameraBounds, 메인 12-08): 걸을 곳 끝이 지도 끝에 붙은 무대는 위·아래만 넓히고,
## 여유가 있는 무대는 지도 그대로. 옆은 그대로. 숫자는 데이터에서 읽는다.


func _theme(map: Rect2, top: float, bottom: float) -> StageTheme:
	var t := StageTheme.new()
	t.background_rect = map
	t.walk_area = PackedVector2Array([Vector2(-100, top), Vector2(100, top), Vector2(100, bottom), Vector2(-100, bottom)])
	return t


func test_tight_map_grows_by_hud() -> void:
	var f := CombatFeelData.new()
	var map := Rect2(-900, -1400, 1800, 2800)
	var t := _theme(map, -1370, 1370)
	var r := CameraBounds.limits(map, t, 1.0, f)
	assert_float(r.position.y).is_equal_approx(-1370 - f.hud_top_px, 0.01)
	assert_float(r.end.y).is_equal_approx(1370 + f.hud_bottom_px, 0.01)
	assert_float(r.position.x).is_equal(map.position.x)
	assert_float(r.end.x).is_equal(map.end.x)


func test_roomy_map_unchanged() -> void:
	var f := CombatFeelData.new()
	var map := Rect2(-1130, -1841, 2258, 3386)
	var t := _theme(map, -1000, 1000)
	assert_object(CameraBounds.limits(map, t, 1.09, f)).is_equal(map)


func test_zoom_and_zones_count() -> void:
	var f := CombatFeelData.new()
	var map := Rect2(-900, -1400, 1800, 2800)
	var t := _theme(map, -1000, 1000)
	var z := ZoneData.new()
	z.walk_area = PackedVector2Array([Vector2(0, -1390), Vector2(10, -1390), Vector2(10, 0)])
	t.zones = [z] as Array[ZoneData]
	var r := CameraBounds.limits(map, t, 2.0, f)
	assert_float(r.position.y).is_equal_approx(-1390 - f.hud_top_px / 2.0, 0.01)  # 구역의 걸을 곳까지, 확대만큼 덜
	assert_float(r.end.y).is_equal(map.end.y)


func test_real_stages_keep_hero_clear_of_hud() -> void:
	var f := Feedback.feel_data()
	for path in ["res://data/stages/hansan_1592.tres", "res://data/stages/chochungdo.tres", "res://data/stages/myeongnyang_1597.tres"]:
		var t := load(path) as StageTheme
		var z := t.camera_zoom if t.camera_zoom > 0.0 else 1.0
		var r := CameraBounds.limits(t.background_rect, t, z, f)
		var span := CameraBounds.walk_span(t)
		var half := 640.0 / z
		var cam_y := maxf(span.x, r.position.y + half)  # 영웅이 맨 위 끝에 섰을 때 카메라 중심
		assert_float((span.x - cam_y) * z + 640.0).is_greater_equal(f.hud_top_px - 0.5)
		cam_y = minf(span.y, r.end.y - half)
		assert_float(640.0 - (span.y - cam_y) * z).is_greater_equal(f.hud_bottom_px - 0.5)
