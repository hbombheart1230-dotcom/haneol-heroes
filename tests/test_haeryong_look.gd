extends GdUnitTestSuite
## 해룡참 크기 (12-18 '너무 크고 계속 때려'): 큰 용은 N번째마다, 겹물결은 물마루만, 판정은 그대로.
## 12-20 순신 효과 스위치 접음: 용 있는 해룡참은 늘 사임당식 4타 틀 (YiFinisherCast) — '지금' 길 cast 시험은 뺌, 계산만 남김.


func _look(every: int, size: float, linger: float, twins: bool, rebeat: bool, crest: bool = true) -> HaeryongLook:
	var l := HaeryongLook.new()
	l.dragon_every = every
	l.size_k = size
	l.linger_k = linger
	l.twins = twins
	l.rebeat_dragon = rebeat
	l.rebeat_crest = crest
	return l


func test_dragon_every_third_starts_with_one() -> void:
	var l := _look(3, 1.0, 1.0, true, true)
	var p := Node.new()
	var got: Array = []
	for i in 7:
		got.append(l.dragon_now(p))
	assert_array(got).is_equal([true, false, false, true, false, false, true])
	assert_bool(_look(1, 1.0, 1.0, true, true).dragon_now(p)).is_true()
	p.free()


func test_shape_scales_size_and_tail_not_shared_data() -> void:
	var d := load("res://data/heroes/ink_dragon/yi_sun_sin.tres") as InkDragonData
	var fx := InkDragonFx.new()
	fx.data = d
	fx.size_k = 2.0
	_look(1, 0.6, 0.5, false, false).shape(fx)
	assert_float(fx.size_k).is_equal_approx(1.2, 0.001)
	assert_float(fx.data.body_len).is_equal_approx(d.body_len * 0.5, 0.001)
	assert_float(d.body_len).is_equal_approx(0.6, 0.001)  # 원본 데이터는 그대로
	fx.free()
