extends GdUnitTestSuite
## 밀려가는 물마루 (33, WaveFront): 구루시마 필살은 살 곳 줄 앞에서 멈춘다. 그림만.


func test_kurushima_wave_passes_the_hero_and_stops_before_the_line() -> void:
	var f := load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData
	var a := f.pilsal_field as WaveFrontData
	assert_object(a).is_not_null()
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.HALF)
	assert_bool(PilsalShapeFx.moves(f)).is_true()
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var v: WaveFront = auto_free(a.make())
		v.setup(a, f.pilsal_range_kind, Vector2(20, 10), dir, f.pilsal_range_exit, f.pilsal_range_size, 0.8, StrikeField.FAR)
		assert_float(v.reach()).is_greater(20.0)
		var lip := v.center + dir * (v.reach() + a.height * WaveFront.LIP)
		assert_bool(PilsalRange.inside(v.kind, v.center, v.dir, v.exit, lip, v.size)).is_true()
		assert_int(v._rows.size()).is_equal(a.drops + 1)
		var sheet := v._rows.filter(func(r: Dictionary) -> bool: return WaveFront.is_sheet(r))
		assert_int(sheet.size()).is_equal(1)
		assert_float(sheet[0]["delay"]).is_equal(0.0)  # 칠 때 바로 영웅 자리에


## 물결 그물: 물마루를 따라 이어진 한 장 (끊긴 조각이 아니다).
func test_wave_is_one_sheet() -> void:
	var v: WaveFront = auto_free(WaveFront.new())
	var arr := v._mesh().surface_get_arrays(0)
	var sheet := 0
	for p: Vector2 in arr[Mesh.ARRAY_VERTEX]:
		sheet += int(p.x <= 1.0)
	assert_int(sheet).is_equal((WaveFront.ACROSS + 1) * (WaveFront.DEEP + 1))
	assert_int((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()).is_equal(WaveFront.ACROSS * WaveFront.DEEP * 6)


## 치고 나면 저절로 사라진다.
func test_wave_goes_away_after_the_strike() -> void:
	var f := load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData
	var v: WaveFront = f.pilsal_field.make()
	v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2.ZERO, Vector2.RIGHT, f.pilsal_range_exit, f.pilsal_range_size, 0.0, StrikeField.FAR)
	add_child(v)
	v.set_process(false)
	assert_int(v.get_child_count()).is_equal(2)
	v.strike()
	v._process(0.1)
	assert_bool(v.is_queued_for_deletion()).is_false()
	v._process(2.0)
	assert_bool(v.is_queued_for_deletion()).is_true()


## 펼친 폴드처럼 넓은 화면에서도 물이 뒤쪽 화면 끝까지 찬다 (마르는 뒤끝 15%는 화면 밖).
func test_water_reaches_the_far_edge_on_a_wide_screen() -> void:
	var f := load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData
	for half: Vector2 in [Vector2(330, 587), Vector2(530, 590)]:
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var v: WaveFront = auto_free(f.pilsal_field.make())
			v.area = Rect2(-half, half * 2.0)
			v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2.ZERO, dir, f.pilsal_range_exit, f.pilsal_range_size, 0.8, StrikeField.FAR)
			assert_float(v.body_px() * 0.85 - v.reach()).is_greater_equal(absf(half.dot(dir)) - 0.01)


## 셰이더와 맞물린 수: 접는 줄, 발치 몫, 넘기는 값의 이름.
func test_shader_and_script_agree() -> void:
	var code := WaveFront.SHADER.code
	for fold: float in [0.55, 0.9]:
		assert_float(fmod(fold * WaveFront.DEEP + 0.5, 1.0)).is_equal_approx(0.5, 0.001)
	assert_str(code).contains("limit - h * (%.1f + RISE" % WaveFront.LIP)
	var f := load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData
	var v: WaveFront = auto_free(f.pilsal_field.make())
	v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2.ZERO, Vector2.RIGHT, f.pilsal_range_exit, f.pilsal_range_size, 0.8, StrikeField.FAR)
	for n: String in ["dir", "travel", "limit", "rough", "lead", "trail", "swell", "half_len"]:
		assert_bool(v._mats[0].get_shader_parameter(n) != null).override_failure_message(n).is_true()
		assert_bool(RegEx.create_from_string("uniform \\w+ %s\\b" % n).search(code) != null).override_failure_message(n).is_true()
