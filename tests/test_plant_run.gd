extends GdUnitTestSuite
## 재기 가지 전용: 이름 가린 바꿈의 짜임 (tools/sim/ap/plant_run.gd).

const PLANT := preload("res://tools/sim/ap/plant_run.gd")


func test_every_person_plays_three_seeds_and_every_seed_has_three_people() -> void:
	for stage: String in PLANT.TURN:
		var by := {}
		for i in 16:
			var who := PLANT.people_of(stage, PLANT.FIRST + 7 * i)
			assert_int(who.size()).is_equal(3)
			for w: int in who:
				(by.get_or_add(w, {}) as Dictionary)[i] = true
		assert_int(by.size()).is_equal(16)
		for a: int in by:
			assert_int((by[a] as Dictionary).size()).is_equal(3)
			for b: int in by:
				if a < b:
					assert_int((by[a] as Dictionary).keys().filter(func(i: int) -> bool: return by[b].has(i)).size()).is_less_equal(1)


func test_key_only_shuffles() -> void:
	for which: int in PLANT.SETS:
		var got: Array = PLANT.key_of(12345, which).values()
		assert_int(got.size()).is_equal((PLANT.SETS[which] as Array).size())
		for x: Array in PLANT.SETS[which]:
			assert_bool(got.has(x)).is_true()


func test_unset_ruler_changes_nothing() -> void:
	assert_float(RulerProbe.windup(0.7)).is_equal(0.7)
	assert_float(RulerProbe.rest(1.3)).is_equal(1.3)
	assert_float(RulerProbe.hp(30.0)).is_equal(30.0)
	assert_int(RulerProbe.damage(9)).is_equal(9)
	assert_int(RulerProbe.cap(12)).is_equal(12)
