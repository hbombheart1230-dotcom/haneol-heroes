extends GdUnitTestSuite
## 맞는 순간의 먼지 겹과 달리는 발굽 (30, BossHitFx).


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
	assert_int(n._puffs.size()).is_equal(2)
	for i in 90:
		n._process(1.0 / 60.0)
	assert_bool(n._dust.visible).is_false()
	assert_int(n._puffs.size()).is_equal(0)


## 소다의 먼지는 맞는 원 끝에서 멈춘다 (메인 12-25: 넓은 먼지 속에 서 있어도 안 맞으면 위험한 데를 거꾸로 알려 준다).
## 뭉치 가운데가 reach까지 가고, 가장 부푼 뭉치에서 눈에 보이는 것은 반의 7할쯤 (영상에서 잼).
func test_giant_dust_stops_at_the_hit_edge() -> void:
	for id: String in ["soda_land", "soda_stomp"]:
		var d := load("res://data/vfx/hit/%s.tres" % id) as BossHitData
		assert_float(d.reach).override_failure_message(id).is_between(0.9, 1.05)
		var past := d.reach + 0.26 * d.dust_size
		assert_bool(past <= 1.07 or (d.dust_alpha <= 0.45 and d.dust_time <= 0.5)).override_failure_message("%s: 원 밖은 옅고 짧은 실먼지만" % id).is_true()
