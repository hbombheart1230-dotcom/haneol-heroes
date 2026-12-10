extends GdUnitTestSuite
## 난이도 사다리 측정 — 어려움·지옥 칸 (자기 전장 1칸) + 흩어짐 끈 어려움 (흩어짐이 압박을 줄이는지 확인용).
## 보고만 (단언 없음), 칸마다 씨앗 12 × 두 봇 (제한 40분). LadderRun 참고.


func after_test() -> void:
	BossSim.reset_globals()


func test_1_hard(timeout := 2400000) -> void:
	await LadderRun.rung(self, "hard", 1)
	assert_bool(true).is_true()  # 보고 sim (단언 없음): [ladder] 줄을 읽는다


func test_2_hard_no_scatter(timeout := 2400000) -> void:
	await LadderRun.rung(self, "hard_no_scatter", 1, false, 0, true)
	assert_bool(true).is_true()  # 보고 sim (단언 없음): [ladder] 줄을 읽는다


func test_3_hell(timeout := 2400000) -> void:
	await LadderRun.rung(self, "hell", 2)
	assert_bool(true).is_true()  # 보고 sim (단언 없음): [ladder] 줄을 읽는다
