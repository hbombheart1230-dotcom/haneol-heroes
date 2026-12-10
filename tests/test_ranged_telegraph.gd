extends GdUnitTestSuite
## 원거리 예고: 데이터 값이 맞고, 사격 예고가 번쩍일 때까지 그려도 탈이 없다.


func test_data_defaults_are_sane() -> void:
	var d := RangedTelegraphData.default()
	assert_int(d.style).is_between(0, 2)
	assert_float(d.alpha_to).is_greater(d.alpha_from)
	assert_float(d.width_to).is_less(12.0)  # 가늘고 날렵하게


func test_shoot_windup_draws_band_for_every_style() -> void:
	var d := RangedTelegraphData.default()
	var old := d.style
	var archer := load("res://data/enemies/waegun_gunner.tres") as EnemyData
	for st in 3:
		d.style = st
		var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
		e.data = archer
		add_child(auto_free(e))
		var a := EnemyAttack.new(archer.attack, 0.0)
		a.state = EnemyAttack.State.WINDUP
		e.attack = a
		for k in [0.0, 0.5, 1.0]:
			RangedTelegraph.draw(e, e, k, k >= 1.0)
	d.style = old


## 조준선은 곧은 도형 선이 아니라 붓 획 그림 띠 (그림 검사 12-02). 그림을 빼면 예전 도형 획.
func test_aim_line_uses_brush_art_quads() -> void:
	var d := RangedTelegraphData.default()
	assert_object(d.brush_art).is_not_null()
	assert_object(RangedTelegraph.art()).is_same(d.brush_art)
	var archer := load("res://data/enemies/waegun_gunner.tres") as EnemyData
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = archer
	add_child(auto_free(e))
	e.attack = EnemyAttack.new(archer.attack, 0.0)
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.aim_dir = Vector2.RIGHT
	var b := InkBatch.new()
	RangedTelegraph.paint(e, b, Vector2.ZERO, 0.5, false, 1)
	assert_int(b.uvs.size()).is_equal(b.points.size())  # 모두 그림 띠
	assert_int(b.points.size() % 4).is_equal(0)
	var keep := d.brush_art
	d.brush_art = null
	var plain := InkBatch.new()
	RangedTelegraph.paint(e, plain, Vector2.ZERO, 0.5, false, 1)
	assert_int(plain.uvs.size()).is_equal(0)
	assert_int(plain.indices.size()).is_greater(0)
	d.brush_art = keep
