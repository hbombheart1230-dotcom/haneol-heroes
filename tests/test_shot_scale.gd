extends GdUnitTestSuite
## 정예·우두머리가 쏘는 탄은 덩치에 맞게 그림만 크다 (EnemyData.shot_scale), 판정은 그대로.


func test_grunt_one_elite_and_boss_bigger() -> void:
	assert_float((load("res://data/enemies/archer.tres") as EnemyData).shot_scale).is_equal(1.0)
	assert_float((load("res://data/enemies/khitan_bow_captain.tres") as EnemyData).shot_scale).is_equal(1.3)
	assert_float((load("res://data/enemies/boss_general.tres") as EnemyData).shot_scale).is_equal(1.6)


func test_scale_only_changes_look_not_hit() -> void:
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.visual_scale = 1.6
	var r := a.radius
	var sp := a.speed
	var dmg := a.damage
	add_child(a)
	assert_float(a.radius).is_equal(r)
	assert_float(a.speed).is_equal(sp)
	assert_int(a.damage).is_equal(dmg)
