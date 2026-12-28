extends GdUnitTestSuite
## 졸병 맞음의 가름 (GruntHow): 대형 줄 · 차례 무리 · 기다리는 무리 · 무리 밖, 넷이 서로 섞이지 않는다.


func test_labels() -> void:
	assert_str(GruntHow.label(true, true, true)).is_equal("line")
	assert_str(GruntHow.label(false, true, true)).is_equal("turn")
	assert_str(GruntHow.label(false, true, false)).is_equal("wait")
	assert_str(GruntHow.label(false, false, false)).is_equal("alone")
