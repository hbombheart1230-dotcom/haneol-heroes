extends GdUnitTestSuite
## 와키자카 단계 넘김·군기 꽂기의 바람은 한 번만 (12-28): 0.5초 뒤 같은 그림이 또 그어져, 사라졌다 다시 깜빡여 보였다.


func test_flag_wind_plays_once() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	assert_object(fx.phase).is_not_null()
	for l in fx.phase.stack.layers:
		assert_object(l.decal).is_not_same(fx.phase.decal)
	assert_int(fx.phase.stack.delays.size()).is_equal(fx.phase.stack.layers.size())
	assert_int(fx.phase.stack.sizes.size()).is_equal(fx.phase.stack.layers.size())
