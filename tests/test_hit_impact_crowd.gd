extends GdUnitTestSuite
## 한 번에 많이 맞을 때 충격 그림의 간단한 모양 (HitImpactData.crowd_full·crowd_streaks): 가장 최근 crowd_full개는 온전히,
## 더 오래된 것만 간단히. 적게 맞을 때는 아무것도 바뀌지 않는다 (2026-12-02 기술 많을 때 끊김: 맞은 적 28마리 = 호출 약 350).


func _layer() -> HitImpactLayer:
	var layer := auto_free(HitImpactLayer.new(HitImpactData.new())) as HitImpactLayer
	add_child(layer)
	return layer


func test_few_hits_are_never_lite() -> void:
	var layer := _layer()
	var full := layer.data.crowd_full
	for i in full:
		layer.add(Vector2(i * 10, 0), Vector2.RIGHT, 1, Color.WHITE)
	for i in full:
		assert_bool(layer._is_crowded(i)).is_false()


func test_many_hits_only_older_are_lite() -> void:
	var layer := _layer()
	var full := layer.data.crowd_full
	var total := full + 10
	for i in total:
		layer.add(Vector2(i * 10, 0), Vector2.RIGHT, 1, Color.WHITE)
	var lite := 0
	for i in total:
		if layer._is_crowded(i):
			lite += 1
	assert_int(lite).is_equal(total - full)
	assert_bool(layer._is_crowded(total - 1)).is_false()  # 가장 최근
	assert_bool(layer._is_crowded(0)).is_true()  # 가장 오래된


func test_spark_is_never_lite() -> void:
	var layer := _layer()
	for i in layer.data.crowd_full + 6:
		layer.add(Vector2(i, 0), Vector2.RIGHT, 1, Color.WHITE)
	layer.add_spark(Vector2.ZERO)
	for i in layer.data.max_active:
		if layer._step[i] == HitImpactLayer.SPARK:
			assert_bool(layer._is_crowded(i)).is_false()
