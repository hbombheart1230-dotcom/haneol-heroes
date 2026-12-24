extends GdUnitTestSuite
## 맞는 순간의 먼지 겹과 달리는 발굽 (30, BossHitDust · BossHitFx.steps). 먼지의 끝은 test_boss_hit_fx의 넓이 시험이 다른 겹과 함께 잰다.


func _node(d: BossHitData) -> BossHitFx:
	var n := BossHitFx.make(d)
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	host.add_child(n)
	return n


## 돌진 길 (갈로한 말발굽): 달린 쪽으로 차례로, 한 번의 튐까지 띠 안에. 옆 띠(길이보다 넓음)도 가로지르지 않는다 (독립 검토 12-25).
func test_a_run_steps_along_the_lane_in_turn() -> void:
	var d := load("res://data/vfx/hit/galohan_hoof.tres") as BossHitData
	var most := 0
	for c: Vector2 in [Vector2(300, 100), Vector2(560, 110), Vector2(165, 320), Vector2(308, 320)]:
		var s := BossHitFx.steps(d, Vector2.ZERO, Vector2(c.x, 0), c.y)
		var r := BossHitFx.step_radius(d, c.y)
		most = maxi(most, s.size())
		for v in s:
			assert_float(v.x).is_between(r * 0.99, c.x - r * 0.99)
			assert_float(absf(v.y) + r).is_less_equal(c.y * 0.5 + 8.0)
			assert_float(v.z).is_equal_approx(d.run_time * v.x / c.x, 0.001)  # 늦음 = 달린 만큼
	assert_int(8 + 2 * most).is_less_equal(d.slots)


## 먼지도 겹 하나: 몇 자리가 터져도 노드 하나, 다 옅어지면 숨는다.
func test_dust_is_one_layer_and_clears() -> void:
	var d := load("res://data/vfx/hit/soda_land.tres") as BossHitData
	var n := _node(d)
	n.hit(Vector2.ZERO, 140.0)
	n.hit(Vector2(200, 0), 140.0)
	assert_bool(n._dust.visible).is_true()
	assert_int(n._dust.puffs.size()).is_equal(2)
	for i in 90:
		n._process(1.0 / 60.0)
	assert_bool(n._dust.visible).is_false()
	assert_int(n._dust.puffs.size()).is_equal(0)


## 보이는 먼지의 끝 = 판정 끝: 뭉치가 클수록 안쪽에서 멈춘다. 거인도 판정보다 크게 그리지 않는다 (메인 12-25).
func test_dust_stops_at_the_hit_edge() -> void:
	for id: String in ["soda_land", "soda_stomp", "galohan_chop", "galohan_push", "galohan_hoof"]:
		var d := load("res://data/vfx/hit/%s.tres" % id) as BossHitData
		assert_float(BossHitDust.edge(d)).override_failure_message(id).is_between(0.9, 1.05)


## 거인의 몸 앞 먼지: 적들 층의 맨 끝에 한 겹, 부품이 사라지면 같이.
func test_giant_dust_also_in_front_of_the_body() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	host.add_child(e)
	e.set_physics_process(false)
	var n := BossHitFx.make(load("res://data/vfx/hit/soda_land.tres"))
	e.add_child(n)
	n.set_process(false)
	n.hit(Vector2.ZERO, 140.0, 0.0, 0.0, e)
	var front := host.get_child(-1) as BossHitDust
	assert_object(front).is_not_null()
	assert_bool(front.over).is_true()
	for i in 90:
		n._process(1.0 / 60.0)
	assert_bool(front.visible).is_false()
	e.remove_child(n)
	assert_bool(front.is_queued_for_deletion()).is_true()
	n.free()
