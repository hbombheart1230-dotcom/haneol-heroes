extends GdUnitTestSuite
## '광폭 · 무적' 글 (38): 몸·고리·방패 위, 붉은 예고 테 아래. 이름표·때는 그대로이고 끝에서만 옅어진다.


func test_the_word_is_over_bodies_and_under_the_red_rim() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	fx.set_process(false)
	fx.add_label(Vector2.ZERO, "광폭 · 무적", Color.WHITE, 80, 1.0, BossFrenzyMark.RIM, BossFrenzyMark.TAG)
	fx.add_label(Vector2.ZERO, "반격", Color.WHITE)
	var n := FrenzyWord.lift(fx, BossFrenzyMark.TAG)
	n.set_process(false)
	assert_int(n.z_index).is_greater(7)
	assert_int(n.z_index).is_less(Enemy.ai_data().telegraph_rim_z)
	assert_bool(fx.has_tag(BossFrenzyMark.TAG)).is_true()
	assert_bool(n._record().is_empty()).is_false()
	assert_int(fx._fx.filter(func(f: Dictionary) -> bool: return f.has(FrenzyWord.OVER)).size()).is_equal(1)  # 다른 글은 그대로
	n._process(0.01)
	assert_bool(n.is_queued_for_deletion()).is_false()
	fx._drop_tag(BossFrenzyMark.TAG)
	n._process(0.01)
	assert_bool(n.is_queued_for_deletion()).is_true()


func test_it_stays_clear_until_the_end() -> void:
	assert_float(FrenzyWord.alpha(0.0)).is_equal(1.0)
	assert_float(FrenzyWord.alpha(0.79)).is_equal(1.0)
	assert_float(FrenzyWord.alpha(0.9)).is_between(0.3, 0.7)
	assert_float(FrenzyWord.alpha(1.0)).is_equal(0.0)


func test_a_giant_word_stays_below_the_health_bar() -> void:
	var seen := Rect2(0, 1000, 700, 1000)
	assert_float(FrenzyWord.under_bar(1050.0, seen)).is_equal_approx(1215.0, 0.1)
	assert_float(FrenzyWord.under_bar(1500.0, seen)).is_equal(1500.0)
	assert_float(FrenzyWord.under_bar(50.0, Rect2())).is_equal(50.0)


## 두 대장이 잇달아 외쳐도 글을 두 번 겹쳐 그리지 않는다.
func test_a_second_roar_reuses_the_word() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	fx.set_process(false)
	for i in 2:
		fx.add_label(Vector2.ZERO, "광폭 · 무적", Color.WHITE, 80, 1.0, BossFrenzyMark.RIM, BossFrenzyMark.TAG)
		FrenzyWord.lift(fx, BossFrenzyMark.TAG)
	assert_int(fx.get_children().filter(func(c: Node) -> bool: return c is FrenzyWord).size()).is_equal(1)
