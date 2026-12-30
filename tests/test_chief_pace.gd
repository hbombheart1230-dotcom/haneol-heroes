extends GdUnitTestSuite
## 큰 적의 급 가름 (ChiefPace): 대장·안 밀리는 졸병·여느 졸병이 섞이지 않는다.


func _foe(path: String) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load(path)
	return e


func test_tiers() -> void:
	assert_str(ChiefPace.tier(_foe("res://data/enemies/silla_relief_chief.tres"))).is_equal("boss")
	assert_str(ChiefPace.tier(_foe("res://data/enemies/heavy.tres"))).is_equal("big")
	assert_str(ChiefPace.tier(_foe("res://data/enemies/chaser.tres"))).is_equal("")


func test_blank_cells_are_not_shared() -> void:
	var a := ChiefPace.blank()
	a["n"] = 3
	assert_int(ChiefPace.blank()["n"]).is_equal(0)
