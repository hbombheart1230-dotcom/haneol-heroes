extends GdUnitTestSuite
## 대장이 쓰러지는 순간 (12-24): 박자 · 글 자리 · 시뮬은 예전 길.


func test_beats_in_order_and_inside_the_finale() -> void:
	var d := BossFallData.get_default()
	assert_vector(d.at(0.0, 1.0)).is_equal(Vector3.ZERO)
	assert_float(d.at(d.hush, 1.0).x).is_equal_approx(0.0, 0.01)  # 숨 멈춤 동안 그대로
	var down := d.at(d.hush + d.fall + 0.1, 1.0)
	assert_float(down.x).is_equal(1.0)  # 다 쓰러진 몸이
	assert_float(down.y).is_equal(0.0)  # 또렷이 보인다
	assert_float(d.at(d.hush + d.fall + d.rest + d.gone, 1.0).y).is_equal(1.0)
	assert_float(d.hush + d.fall + d.rest + d.gone).is_less(d.full)
	assert_float(d.word_at).is_greater(d.hush + d.fall + d.rest)  # 글은 쓰러진 뒤에
	assert_float(d.at(d.full * 0.5, 0.5).y).is_equal(1.0)  # 짧은 중간 우두머리도 같은 차례


func test_words_stand_away_from_the_bodies() -> void:
	var d := BossFallData.get_default()
	var band := BossFallData.clear_y(d.band_ys, [0.45, 0.6])
	assert_float(band).is_not_equal(0.5)
	var stamp := BossFallData.clear_y(d.stamp_ys, [0.45, 0.6, band])
	assert_float(absf(stamp - band)).is_greater(0.1)


func test_every_boss_can_kneel_or_fall() -> void:
	for id: String in PilsalHitLookData.get_default().bosses:
		var ed := load("res://data/enemies/%s.tres" % id) as EnemyData
		var l := EnemySprite3D.live_data(ed)
		assert_bool(l.clip(BreakSlump.KEY if ed.defeat_retreat else "death").is_empty()).override_failure_message(id).is_false()


func test_sim_keeps_the_old_way() -> void:
	GameTime.clock = func() -> int: return 0
	assert_bool(BossFall.start(null)).is_false()
	GameTime.clock = Callable()
