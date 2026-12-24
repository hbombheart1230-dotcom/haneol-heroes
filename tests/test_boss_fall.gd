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
	assert_vector(d.words([0.4, 0.6])).is_equal(d.split)
	assert_vector(d.words([0.2, 0.33])).is_equal(d.below)
	assert_vector(d.words([0.7, 0.85])).is_equal(d.above)
	for v: Vector2 in [d.split, d.below, d.above]:
		assert_float(absf(v.x - v.y)).is_greater(0.19)  # 띠와 '승리'가 안 겹친다


func test_the_element_leaves_and_is_gone() -> void:
	var d := BossFallData.get_default()
	assert_float(FrenzyAuraFx.leaving(0.0, d.element_time)).is_equal(0.0)
	assert_float(FrenzyAuraFx.leaving(d.element_time * 0.4, d.element_time)).is_equal_approx(1.0, 0.01)
	assert_float(FrenzyAuraFx.leaving(d.element_time, d.element_time)).is_equal(0.0)
	assert_float(d.end()).is_less(d.full)


func test_every_boss_can_kneel_or_fall() -> void:
	for id: String in PilsalHitLookData.get_default().bosses:
		var ed := load("res://data/enemies/%s.tres" % id) as EnemyData
		var l := EnemySprite3D.live_data(ed)
		assert_bool(l.clip(BreakSlump.KEY if ed.defeat_retreat else "death").is_empty()).override_failure_message(id).is_false()


func test_sim_keeps_the_old_way() -> void:
	GameTime.clock = func() -> int: return 0
	assert_bool(BossFall.start(null)).is_false()
	GameTime.clock = Callable()


func test_body_is_wiped_from_the_feet_not_ghosted() -> void:
	for wide: float in [1.0, 1.6]:
		assert_float(BossFall.wipe(0.0, wide)).is_greater(0.5)
		assert_float(BossFall.wipe(0.5, wide)).is_equal_approx(0.5, 0.001)
		assert_float(BossFall.wipe(1.0, wide)).is_less(0.5)
	assert_float(BossFallData.get_default().gone).is_less_equal(0.4)


## 중간 우두머리·정예는 이 길이 아니다 (판을 멈추거나 화면을 옮기지 않는다).
func test_mid_bosses_do_not_take_the_big_scene() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.trim_suffix(".remap").ends_with(".tres") else null
		if d and d.boss_feel and not d.is_boss:
			n += 1
			var e: Enemy = auto_free(Enemy.new())
			e.data = d
			assert_bool(BossFall.start(e)).override_failure_message(f).is_false()
	assert_int(n).is_greater(5)
