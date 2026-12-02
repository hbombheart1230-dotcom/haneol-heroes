extends GdUnitTestSuite
## 예고 모양 묶음 키 (2026-12-02): 크기를 한 수로 더해 만들면 길이 171·반폭 15와 길이 172·반폭 5가 겹쳐
## 한 예고가 다른 예고의 모양으로 그려졌다.


func after_test() -> void:
	TelegraphPaint._cache.clear()


func test_different_sizes_do_not_share_a_shape() -> void:
	TelegraphStyleData.default().look = TelegraphStyleData.BRUSH_WASH
	TelegraphPaint._cache.clear()
	var node: Node2D = auto_free(Node2D.new())
	add_child(node)
	node.draw.connect(func() -> void:
		for dims in [[171.0, 15.0], [172.0, 5.0]]:
			TelegraphPaint.band(node, Vector2.ZERO, Vector2(dims[0], 0), Vector2(0, dims[1]), 0.5, false, true, true))
	node.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(TelegraphPaint._cache.size()).is_equal(4)  # 두 크기 × (채움, 테)
