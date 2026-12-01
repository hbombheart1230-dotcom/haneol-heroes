extends GdUnitTestSuite
## 난이도 사다리 측정 — 보통 칸 (자기 전장, 원정: 실제처럼 성장한 영웅). 어려움·지옥은 test_ladder_hard_sim.
## 보고만 (단언 없음), 칸마다 씨앗 12 × 두 봇이라 칸마다 시험 하나 (제한 40분). LadderRun 참고. HH_LADDER_STAGE=<전장 id> (기본 한산).


func after_test() -> void:
	BossSim.reset_globals()


func test_1_own_normal(timeout := 2400000) -> void:
	await LadderRun.rung(self, "own_normal", 0)
	assert_bool(true).is_true()


## 원정: 자기 전장 하나 깬 뒤 (지금 만든 전장으로는 이것이 실제).
func test_2_expedition_normal_grown1(timeout := 2400000) -> void:
	await LadderRun.rung(self, "expedition_normal_g1", 0, true, 1)
	assert_bool(true).is_true()


## 원정: 자기 전장 셋 다 깬 뒤 (0.5 전장 12개 기준).
func test_3_expedition_normal_grown3(timeout := 2400000) -> void:
	await LadderRun.rung(self, "expedition_normal_g3", 0, true, 3)
	assert_bool(true).is_true()
