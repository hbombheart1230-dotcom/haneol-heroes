extends GdUnitTestSuite
## 패 피해 표 (보고용, 값 확인 없음): gwanggaeto. tests/card_damage_lib.gd

const Lib := preload("res://tests/card_damage_lib.gd")


func after_test() -> void:
	BossSim.reset_globals()


func test_table(timeout := 7000000) -> void:
	for mode in 2:
		await Lib.table(self, "gwanggaeto", mode)
	assert_bool(true).is_true()
