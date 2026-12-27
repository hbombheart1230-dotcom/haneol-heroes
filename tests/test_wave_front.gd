extends GdUnitTestSuite
## 밀려가는 물마루 (33, WaveFront): 구루시마 필살은 살 곳 줄 앞에서, 오이당 배 튕기기는 판정 반지름 안에서 멈춘다. 그림만.


func test_kurushima_wave_passes_the_hero_and_stops_before_the_line() -> void:
	var f := load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData
	var a := f.pilsal_field as WaveFrontData
	assert_object(a).is_not_null()
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.HALF)
	assert_bool(PilsalShapeFx.moves(f)).is_true()
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		var v: WaveFront = auto_free(a.make())
		v.setup(a, f.pilsal_range_kind, Vector2(20, 10), dir, f.pilsal_range_exit, f.pilsal_range_size, 0.8, StrikeField.FAR)
		assert_float(v.reach()).is_greater(20.0)
		var lip := v.center + dir * (v.reach() + a.height * WaveFront.LIP)
		assert_bool(PilsalRange.inside(v.kind, v.center, v.dir, v.exit, lip, v.size)).is_true()
		assert_int(v._rows.size()).is_equal(a.drops + 1)
		var sheet := v._rows.filter(func(r: Dictionary) -> bool: return WaveFront.is_sheet(r))
		assert_int(sheet.size()).is_equal(1)
		assert_float(sheet[0]["delay"]).is_equal(0.0)  # 칠 때 바로 영웅 자리에


func test_oidang_splash_stays_in_the_fan_and_goes_away() -> void:
	var s := load("res://data/enemies/frenzy_skill/oidang.tres") as BossFrenzySkillData
	var a := s.attack.debuff.splash
	assert_object(a).is_not_null()
	assert_float(a.fan_degrees).is_less_equal(s.attack.angle_degrees)
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	GameTime.clock = func() -> float: return 1.0
	assert_object(WaveFront.burst(host, a, Vector2.ZERO, Vector2.DOWN, s.attack.radius)).is_null()
	GameTime.clock = Callable()
	assert_object(WaveFront.burst(host, null, Vector2.ZERO, Vector2.DOWN, 400.0)).is_null()
	var v := WaveFront.burst(host, a, Vector2(30, 40), Vector2.DOWN, s.attack.radius)
	v.set_process(false)
	assert_float(v.reach() + a.height * WaveFront.FAN_LIP).is_less_equal(s.attack.radius + 0.01)
	assert_float(v.reach()).is_greater(a.from_px)
	v._process(0.1)
	assert_bool(v.is_queued_for_deletion()).is_false()
	v._process(2.0)
	assert_bool(v.is_queued_for_deletion()).is_true()


## 물결 그물: 물마루를 따라 이어진 한 장 (끊긴 조각이 아니다).
func test_wave_is_one_sheet() -> void:
	var v: WaveFront = auto_free(WaveFront.new())
	var arr := v._mesh().surface_get_arrays(0)
	var sheet := 0
	for p: Vector2 in arr[Mesh.ARRAY_VERTEX]:
		sheet += int(p.x <= 1.0)
	assert_int(sheet).is_equal((WaveFront.ACROSS + 1) * (WaveFront.DEEP + 1))
	assert_int((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()).is_equal(WaveFront.ACROSS * WaveFront.DEEP * 6)
