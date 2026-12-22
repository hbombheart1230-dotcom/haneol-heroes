extends GdUnitTestSuite
## 영웅이 우두머리를 쓰러뜨리는 시간 (보고용, tests/hero_boss_ttk.gd): 반격 창 10초마다. 주인 영웅별로 나눠 (전장 셋 × 영웅 넷 × 씨앗 셋).
## [hero-ttk] 줄. 반격 간격 4·6·10초 셋 (test_hero_boss_ttk_c4·c6·c10)을 견준다.

const Ttk := preload("res://tests/hero_boss_ttk.gd")
const GAP := 10.0


func after_test() -> void:
	BossSim.reset_globals()


func test_yi_stages(timeout := 1500000) -> void:
	assert_int(await Ttk.table(self, GAP, "yi_sun_sin")).is_equal(36)


func test_gwanggaeto_stages(timeout := 1500000) -> void:
	assert_int(await Ttk.table(self, GAP, "gwanggaeto")).is_equal(36)


func test_sejong_stages(timeout := 1500000) -> void:
	assert_int(await Ttk.table(self, GAP, "sejong")).is_equal(36)


func test_saimdang_stages(timeout := 1500000) -> void:
	assert_int(await Ttk.table(self, GAP, "shin_saimdang")).is_equal(36)
