extends GdUnitTestSuite
## 정음진 작은 글자 줄 (SjBand, 28): 그물에 스물여덟 자가 획순대로 있고, 사용자가 정한 크기·회전·지속은 그대로며, 박자마다 한 줄만 진해진다.


func _data() -> SjLetterData:
	return load("res://data/vfx/sj_letters.tres") as SjLetterData


func _tap() -> JeongeumSkill:
	return (load("res://data/heroes/sejong.tres") as HeroData).kit.tap as JeongeumSkill


func test_mesh_holds_every_letter_in_stroke_order() -> void:
	var arr := SjLetterMesh.mesh().surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var seen := {}
	var last := {}
	for q in uv:
		var li := floori((q.x + 2.0) / 4.0)
		seen[li] = true
		assert_bool(q.y >= float(last.get(li, 0.0)) - 0.0001).override_failure_message("글자 %d 획순" % li).is_true()  # 길 몫은 획순대로 늘기만
		last[li] = q.y
	assert_int(seen.size()).is_equal(JamoStrokes.STROKES.size())
	for li in seen:
		assert_float(last[li]).is_equal_approx(1.0, 0.001)


## 사용자가 정한 것 (장부 12-18~12-21): 크기·겹·빠르기·지속은 그대로, 바꾼 것은 그리는 법과 박자뿐.
func test_user_decided_band_is_untouched() -> void:
	var s := _tap()
	assert_object(s.letters).is_not_null()
	assert_object(s.vfx_hit).is_not_null()  # 맞는 순간의 금빛 불티는 26 그대로
	assert_float(s.glyph_scale).is_equal(0.525)  # 12-21 "반으로 더 줄여" + 폰에서 1.2배
	assert_float(s.spin).is_equal(1.9)
	assert_float(s.duration).is_equal(2.5)
	assert_float(s.band_gap).is_equal(64.0)
	assert_float(s.band_outer_spacing).is_equal(62.5)


func test_one_row_at_a_time_takes_the_beat() -> void:
	for beat in 6:
		var now := beat * 0.5 + 0.01
		var fresh := 0
		for row in 3:
			var ago := SjBand.since(now, 0.5, row, 3)
			if ago >= 0.0 and ago < 0.1:
				fresh += 1
				assert_int(row).is_equal(beat % 3)
		assert_int(fresh).is_equal(1)
	assert_float(SjBand.since(-0.1, 0.5, 0, 3)).is_equal(-1.0)
	assert_float(SjBand.since(0.2, 0.5, 1, 3)).is_equal(-1.0)  # 바깥 줄은 제 차례가 올 때까지


func test_extra_star_turns_back_inside_the_view() -> void:
	var view := Rect2(-270, -480, 540, 960)
	assert_vector(MeteorSkill.extra_spot(Vector2.ZERO, 0, 1, 130.0, Rect2())).is_equal(Vector2(169, 0))  # 화면을 모르면 그대로
	assert_vector(MeteorSkill.extra_spot(Vector2.ZERO, 0, 1, 130.0, view)).is_equal(Vector2(169, 0))
	assert_vector(MeteorSkill.extra_spot(Vector2(150, 0), 0, 1, 130.0, view)).is_equal(Vector2(-19, 0))  # 오른쪽 끝이면 왼쪽으로
