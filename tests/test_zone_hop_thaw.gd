extends GdUnitTestSuite
## 구역을 넘는 동안 얼린 조작 노드 하나가 지워져도 풀기가 끝나고 남은 것이 돌아온다 (12-23: 지워진 객체가 열쇠인 사전을
## 바로 돌면 엔진이 처음으로 되돌아가 끝없이 돎 — 봇 셈에서 실제로 남).


func test_thaw_ends_when_a_frozen_node_was_freed() -> void:
	var z: ZoneHop = auto_free(ZoneHop.new())
	var gone := Node.new()
	var kept: Node = auto_free(Node.new())
	for n: Node in [gone, kept]:
		z._frozen[n] = Node.PROCESS_MODE_ALWAYS
		n.process_mode = Node.PROCESS_MODE_DISABLED
	gone.free()
	z._freeze_input(false)
	assert_int(kept.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	assert_dict(z._frozen).is_empty()
