extends GdUnitTestSuite
## 글자 예열 시간 예산 (12-31): 조각 나누기는 글을 바꾸지 않고, 예산 길은 모든 조각을 그리고 사라진다.


func test_pieces_join_back_to_the_same_text_in_order() -> void:
	var list: Array = [[UiStyle.BODY_FONT, "가나다라마바사", 24, 5], [UiStyle.TITLE_FONT, "0123456789", 40, 4]]
	var out := WarmTextPieces.pieces(list, 4)
	var joined := {}
	for p: Array in out:
		assert_int(String(p[1]).length()).is_less_equal(4)
		var k := "%s|%d|%d" % [(p[0] as Font).get_instance_id(), p[2], p[3]]
		joined[k] = String(joined.get(k, "")) + String(p[1])
	assert_str(joined["%s|24|5" % UiStyle.BODY_FONT.get_instance_id()]).is_equal("가나다라마바사")
	assert_str(joined["%s|40|4" % UiStyle.TITLE_FONT.get_instance_id()]).is_equal("0123456789")


func test_digits_come_first_and_the_rest_keep_their_order() -> void:
	var a: Array = [UiStyle.BODY_FONT, "가나", 20, 4]
	var d: Array = [UiStyle.TITLE_FONT, "0123456789", 40, 4]
	var c: Array = [UiStyle.BODY_FONT, "0123456789:", 34, 6]
	var b: Array = [UiStyle.BODY_FONT, "다라", 20, 4]
	var out := WarmTextPieces.digits_first([a, d, b, c])
	assert_array(out).is_equal([d, c, a, b])


func test_budget_layer_draws_every_piece_then_leaves() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var layer := FxWarmupLayer.new()
	var long := ""
	for i in 120:
		long += char(0xAC00 + i)
	layer.texts = [[UiStyle.BODY_FONT, long, 24, 5]]
	layer.text_budget_us = 1  # 한 틀에 한 조각만 (가장 잘게)
	holder.add_child(layer)
	var need := WarmTextPieces.pieces(layer.texts, FxWarmupLayer.PIECE_CHARS).size()
	var seen := 0
	for i in need + 60:
		if not is_instance_valid(layer):
			break
		seen = maxi(seen, layer._piece_i)
		await get_tree().process_frame
	assert_bool(is_instance_valid(layer)).is_false()
	assert_int(seen).is_equal(need)


func test_a_big_budget_finishes_in_one_draw() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var layer := FxWarmupLayer.new()
	layer.texts = [[UiStyle.BODY_FONT, "가나다라마바사아자차", 24, 5]]
	layer.text_budget_us = 10_000_000
	holder.add_child(layer)
	for i in 4:
		await get_tree().process_frame
	assert_int(layer._piece_i).is_equal(layer._pieces.size())
