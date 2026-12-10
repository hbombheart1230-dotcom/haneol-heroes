extends GdUnitTestSuite
## 처치 자국·먹방울은 붓 그림 한 장(네 점)씩 (2026-12-03: 몰릴 때 점 백여 개짜리 모양을 매 틀 만들던 몫을 줄임), 방울 상한.


func test_stamp_is_four_points_of_brush_art() -> void:
	var b := InkBatch.new()
	KillFx._stamp(b, Vector2(100, 50), 10.0, 0.0, Color.BLACK)
	assert_int(b.points.size()).is_equal(4)
	assert_int(b.uvs.size()).is_equal(4)
	assert_vector(b.points[0]).is_equal_approx(Vector2(90, 40), Vector2.ONE * 0.01)
	assert_vector(b.points[2]).is_equal_approx(Vector2(110, 60), Vector2.ONE * 0.01)
	KillFx._stamp(b, Vector2.ZERO, 0.0, 0.0, Color.BLACK)  # 다 사그라진 것은 안 그림
	assert_int(b.points.size()).is_equal(4)


func test_drop_cap() -> void:
	var feel := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_int(feel.max_drops).is_equal(72)
	var k: KillFx = auto_free(KillFx.new(feel))
	k.drops(Vector2.ZERO, Vector2.UP, 200)
	assert_int(k.drop_count()).is_equal(72)


## 바닥 자국만 남으면 초당 20번만 다시 그린다 (2026-12-03 한가한 틀): 시체·방울·다른 조각이 있으면 매 틀.
func test_only_marks_left_is_paced() -> void:
	var k: KillFx = auto_free(KillFx.new())
	assert_bool(k._only_marks()).is_true()  # 빈 것도 (그릴 것이 없으면 _shown이 막는다)
	k._bits.append({"kind": "mark", "pos": Vector2.ZERO, "t": 0.0, "life": 5.0, "r": 10.0, "seed": 1.0})
	assert_bool(k._only_marks()).is_true()
	k._bits.append({"kind": "smoke", "pos": Vector2.ZERO, "t": 0.0, "life": 1.0, "r": 10.0, "seed": 1.0})
	assert_bool(k._only_marks()).is_false()


func test_resting_numbers_are_paced_but_rising_ones_are_not() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	var rise := Feedback.feel_data().impact_data().number_rise_time
	fx._fx.append({"kind": "number", "t": 0.5, "rt": rise + 0.1, "dur": 1.0})
	assert_bool(fx._only_resting_numbers()).is_equal(rise > 0.0)
	fx._fx.append({"kind": "number", "t": 0.01, "rt": 0.01, "dur": 1.0})  # 막 떠오르는 숫자
	assert_bool(fx._only_resting_numbers()).is_false()
