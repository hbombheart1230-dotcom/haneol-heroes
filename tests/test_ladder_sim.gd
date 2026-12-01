extends GdUnitTestSuite
## 난이도 사다리 측정 — 보통 칸 (자기 전장, 원정). 어려움·지옥은 test_ladder_hard_sim. 판 밖 성장은 없다 (2026-12-01).
## 보고만 (단언 없음), 칸마다 씨앗 12 × 두 봇이라 칸마다 시험 하나 (제한 40분). LadderRun 참고. HH_LADDER_STAGE=<전장 id> (기본 한산).


func after_test() -> void:
	BossSim.reset_globals()


func test_1_own_normal(timeout := 2400000) -> void:
	await LadderRun.rung(self, "own_normal", 0)
	assert_bool(true).is_true()  # 보고 sim (단언 없음): [ladder] 줄을 읽는다


## 원정 (판 밖 성장 없음, 사용자 2026-12-01 "판 밖 성장 없앰"): 사다리 덤만 (똑똑함 +1, 수치 덤은 데이터 값).
func test_2_expedition_normal(timeout := 2400000) -> void:
	await LadderRun.rung(self, "expedition_normal", 0, true)
	assert_bool(true).is_true()  # 보고 sim (단언 없음): [ladder] 줄을 읽는다
