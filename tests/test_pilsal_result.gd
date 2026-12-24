extends GdUnitTestSuite
## 필살 마지막 타의 끝 (12-24 사용자 "맞는 건지 마는 건지 모르겠네"): 맞음·막음·피함을 모든 대장 한 곳에서.

func test_flame_stands_up_from_its_line() -> void:
	for ends: Array in [[Vector2(-40, 0), Vector2(40, 0)], [Vector2(40, 0), Vector2(-40, 0)], [Vector2(0, 0), Vector2(5, -90)], [Vector2(0, -90), Vector2(3, 0)]]:
		var x := FlowTongue.frame_of(ends[0], ends[1], 50.0)
		assert_vector(x * Vector2(0, 1)).is_equal_approx(ends[0], Vector2(0.01, 0.01))
		assert_vector(x * Vector2(1, 1)).is_equal_approx(ends[1], Vector2(0.01, 0.01))
		assert_float((x * Vector2(0.5, 0) - x * Vector2(0.5, 1)).y).is_less(0.0)


func test_every_boss_has_its_own_bits() -> void:
	var d := PilsalHitLookData.get_default()
	assert_int(d.bosses.size()).is_equal(12)
	for id: String in d.bosses:
		var ed := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_str(String(ed.id)).is_equal(id)
		assert_int(int(d.look(ed.id)["n"])).is_between(4, 16)
	assert_float(d.fly_time + d.down_time).is_less_equal(0.6)  # 그 뒤 바로 조작
	assert_float(PilsalResult.palette(null).body.a).is_equal(1.0)


func test_block_word_is_not_doubled() -> void:
	assert_int(PilsalResult.guards(null)).is_equal(0)
	assert_bool(GuardStroke.small_word).is_true()


func test_big_loss_stays_on_the_bar_before_it_drops() -> void:
	var v := HpViewState.new()
	v.tick(0.016, 100, 100)
	HpViewState.hold_chunk(10.0)
	v.tick(0.1, 60, 100)
	assert_float(v.shown).is_equal(1.0)
	HpViewState.hold_chunk(-1.0)
	v.tick(0.1, 60, 100)
	assert_float(v.shown).is_less(1.0)
