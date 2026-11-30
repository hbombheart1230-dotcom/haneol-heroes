extends GdUnitTestSuite
## 회피 성공(튕김)·반격(한칼) 연출 (ParryFeelData·ParryFx): 데이터, 자세 무너짐 범위, 보통 연출 없음.

const ENEMY := preload("res://scenes/enemy.tscn")
const DIR := "res://data/feel/parry/"


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = auto_free(ENEMY.instantiate())
	e.data = load("res://data/enemies/waegun_gunner.tres")
	add_child(e)
	e.global_position = pos
	return e


func test_active_feel_loads_and_adds_only_visuals() -> void:
	var d := ParryFeelData.get_default()
	assert_int(d.spark_count).is_greater(0)  # 추천: 튕김 불꽃
	assert_float(d.spark_time).is_between(0.3, 0.6)  # 기준 약 0.45초
	assert_float(d.stagger_radius).is_equal(0.0)  # 추천은 적 행동을 안 건드림
	var c := load(DIR + "c_slash.tres") as ParryFeelData
	assert_float(c.slash_time).is_between(0.3, 0.7)  # 한칼 기준 약 0.5초 (아직 켜지 않음: 지금 반격 큰 그림에 가려짐)


func test_comparison_presets_load_and_none_is_all_zero() -> void:
	for n in ["none", "a_spark", "b_stagger", "c_slash"]:
		assert_object(load(DIR + n + ".tres") as ParryFeelData).is_not_null()
	var z := load(DIR + "none.tres") as ParryFeelData
	assert_int(z.spark_count).is_equal(0)
	assert_float(z.slash_len).is_equal(0.0)
	assert_float(z.evade_stop_time).is_equal(0.0)
	assert_float(z.counter_stop_time).is_equal(0.0)
	assert_float(z.stagger_radius).is_equal(0.0)


func test_stagger_stuns_only_enemies_inside_the_radius() -> void:
	var near := _enemy_at(Vector2(100, 0))
	var far := _enemy_at(Vector2(900, 0))
	assert_int(ParryFx.stagger_near(get_tree(), Vector2.ZERO, 280.0, 0.7)).is_equal(1)
	assert_bool(near.is_stunned()).is_true()
	assert_bool(far.is_stunned()).is_false()


func test_effects_without_feedback_do_nothing() -> void:
	ParryFx.on_evade(null, ParryFeelData.new())
	ParryFx.on_counter(null, ParryFeelData.new())
	assert_int(ParryFx.stagger_near(null, Vector2.ZERO, 100.0, 1.0)).is_equal(0)
