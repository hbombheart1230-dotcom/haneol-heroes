extends GdUnitTestSuite
## 땅굴로 지나는 적의 앞머리 획 (38): 나아가는 쪽 앞에서 양옆 뒤로 갈라지고, 이 획이 없는 벌은 예전 둔덕 그대로.

const DEULKKOT := "res://data/vfx/element/elite/deulkkot.tres"


func test_the_wake_opens_backward_from_the_front() -> void:
	for deg in [0.0, 70.0, 200.0]:
		var way := Vector2.from_angle(deg_to_rad(deg))
		var arms := LeapWake.arms(way, 60.0, 0.3)
		assert_int(arms.size()).is_equal(LeapWake.ARMS.size() * 2)
		for i in range(0, arms.size(), 2):
			var a := Vector2.from_angle(arms[i][1])
			var b := Vector2.from_angle(arms[i + 1][1])
			assert_float(a.dot(way)).is_less(0.0)  # 뒤로
			assert_float(a.dot(way)).is_equal_approx(b.dot(way), 0.001)  # 좌우 짝
			assert_float(a.dot(way.orthogonal()) * b.dot(way.orthogonal())).is_less(0.0)
			assert_float((arms[i][0] as Vector2).dot(way)).is_greater(0.0)  # 뿌리는 앞머리


func test_only_brushes_with_a_burrow_stroke_change() -> void:
	assert_object((load(DEULKKOT) as EliteBrushData).burrow_tex).is_not_null()
	assert_bool(LeapWake.draw(null, null, Vector2.DOWN, 60.0, 0.0)).is_false()
	assert_bool(LeapWake.draw(null, load("res://data/vfx/element/elite/yodong.tres") as EliteBrushData, Vector2.DOWN, 60.0, 0.0)).is_false()


## 두 적의 땅굴이 이 벌을 쓰고, 솟을 때의 획은 판정 원 끝까지 닿되 넘지 않는다 (보이는 굵기의 바깥).
func test_the_burst_reaches_the_edge_of_the_circle() -> void:
	var b := load(DEULKKOT) as EliteBrushData
	for id in ["cc2_bamboo_mantis", "cc2_old_frog"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(d.attack_fx.at_home(load("res://data/vfx/element/jungnim_leaves.tres") as BossElementSet).element_set().elite).is_same(b)
		for a: EnemyAttackData in d.patterns:
			if not a.leap:
				continue
			assert_object(EliteBrush.led(b, a)).is_same(b.slam)
			var host := auto_free(Node2D.new()) as Node2D
			add_child(host)
			for s: ElementStrokeFx in ElementStrokeFx.ring(host, b.slam, Vector2.ZERO, Vector2.DOWN, a.radius, 0.0, 1):
				var edge := s.radius * s.spiral_out + s.width * 0.5
				assert_float(edge).is_between(a.radius * 0.9, a.radius * 1.01)
