extends GdUnitTestSuite
## 필살 답 공용 표식 (12-18 메인): 수치는 Resource, 가장 가까운 대상, 답 물체를 쓰는 대장이 모두 켰는지.


func test_defaults_from_resource() -> void:
	var d := AnswerMark.DEFAULT
	assert_float(d.ring).is_greater(0.0)
	assert_float(d.rim_width).is_greater(0.0)
	assert_float(d.boss_dim).is_less(1.0)
	assert_float(d.boss_dim).is_greater(0.5)
	assert_int(d.top_z).is_greater(20)  # 맞음 섬광(20) 위


func test_nearest_picks_closest() -> void:
	var a := auto_free(Enemy.new()) as Enemy
	var b := auto_free(Enemy.new()) as Enemy
	a.position = Vector2(300, 0)
	b.position = Vector2(-90, 40)
	var list: Array[Enemy] = [a, b]
	assert_object(AnswerMark.nearest(list, Vector2.ZERO)).is_same(b)
	assert_object(AnswerMark.nearest([] as Array[Enemy], Vector2.ZERO)).is_null()


## 와키(군기)·소다(화약통)·시마즈(북수)가 같은 표식을 쓴다: 답 물체 대장은 mark_targets.
func test_three_bosses_share_the_mark() -> void:
	for path in ["soda_keg", "shimazu_drummers"]:
		var d := load("res://data/combat/pilsal_answer/%s.tres" % path) as PilsalAnswerData
		assert_bool(d.mark_targets).override_failure_message(path).is_true()
	assert_bool(ResourceLoader.exists("res://data/combat/answer_mark.tres")).is_true()
