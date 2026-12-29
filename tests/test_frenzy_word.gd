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
