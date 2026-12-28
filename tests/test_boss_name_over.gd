extends GdUnitTestSuite
## 대장 이름표는 제 몸 그림 위, 붉은 예고 테 아래 (12-29). 막대를 끈 설정에서는 전처럼 적이 스스로 그린다.


func after_test() -> void:
	GameSettings.enemy_hp_bars = true


func _boss() -> Enemy:
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/myeongnyang_kurushima.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_boss_name_is_drawn_over_its_body_and_under_the_red_telegraph() -> void:
	GameSettings.enemy_hp_bars = true
	var e := _boss()
	assert_bool(e.data.is_boss).is_true()
	var y := EnemyNameTag.base_y(e)
	var bars: EnemyBars = auto_free(EnemyBars.new())
	add_child(bars)
	bars.set_process(false)
	assert_int(bars.bars().size()).is_equal(0)  # 막대는 여전히 위 띠에만
	assert_array(bars._bosses).contains_exactly([e])
	assert_bool(e.has_meta(EnemyNameTag.OVER)).is_true()  # 적 스스로는 안 그린다 (두 번 안 뜬다)
	assert_int(bars.z_index).is_greater(e.z_index)
	assert_int(bars.z_index).is_less(Enemy.ai_data().telegraph_rim_z)
	assert_float(EnemyNameTag.base_y(e)).is_equal(y)  # 자리·크기는 그대로
	assert_int(EnemyNameTag.name_px(e)).is_equal(EnemyNameTag.BOSS_PX)


func test_names_go_back_when_bars_are_off() -> void:
	GameSettings.enemy_hp_bars = true
	var e := _boss()
	var bars: EnemyBars = auto_free(EnemyBars.new())
	add_child(bars)
	bars.set_process(false)
	bars.bars()
	GameSettings.enemy_hp_bars = false
	bars.bars()
	assert_bool(e.has_meta(EnemyNameTag.OVER)).is_false()
	assert_array(bars._bosses).is_empty()
