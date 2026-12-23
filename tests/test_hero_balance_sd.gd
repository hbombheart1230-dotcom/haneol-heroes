extends GdUnitTestSuite
## 영웅 균형 재기 (12-23, 보고용): shin_saimdang. 부분은 HH_BAL_PART (tests/hero_balance_lib.gd). 값 확인 없음.

const Lib := preload("res://tests/hero_balance_lib.gd")


func after_test() -> void:
	BossSim.reset_globals()


func test_balance_report(timeout := 7000000) -> void:
	await Lib.run_part(self, "shin_saimdang")
	assert_bool(true).is_true()
