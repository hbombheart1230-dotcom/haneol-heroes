extends GdUnitTestSuite
## 견딜 수 있는 빗나감률 — gyeongbokgung_1433 (MissSweep 참고). HH_SWEEP_LEVEL=0/1/2일 때만 돈다. 보고만 (단언 없음): [miss50] 줄.

const STAGE := "gyeongbokgung_1433"


func after_test() -> void:
	BossSim.reset_globals()
	MissSweep.restore()


func test_1_miss00(timeout := 1800000) -> void:
	await MissSweep.point(self, STAGE, 0.0)
	assert_bool(true).is_true()


func test_2_miss15(timeout := 1800000) -> void:
	await MissSweep.point(self, STAGE, 0.15)
	assert_bool(true).is_true()


func test_3_miss30(timeout := 1800000) -> void:
	await MissSweep.point(self, STAGE, 0.3)
	assert_bool(true).is_true()


func test_4_miss45(timeout := 1800000) -> void:
	await MissSweep.point(self, STAGE, 0.45)
	assert_bool(true).is_true()


func test_5_miss60(timeout := 1800000) -> void:
	await MissSweep.point(self, STAGE, 0.6)
	assert_bool(true).is_true()


func test_9_report() -> void:
	MissSweep.report(STAGE)
	assert_bool(true).is_true()
