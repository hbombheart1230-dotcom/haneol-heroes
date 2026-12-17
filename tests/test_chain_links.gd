extends GdUnitTestSuite
## 고리 이음 사슬 (12-17 사용자 '가'): 베를레 줄 길이 유지·고정점·처짐, 고리 수, 스위치.


func test_rope_keeps_length_and_pins() -> void:
	var r := VerletRope.new()
	r.reset(Vector2.ZERO, Vector2(300, 0), 14, 1.1)
	for i in 120:
		r.step(1.0 / 60.0, Vector2.ZERO, Vector2(300, 0))
	assert_vector(r.points[0]).is_equal(Vector2.ZERO)
	var total := 0.0
	for i in 13:
		total += r.points[i].distance_to(r.points[i + 1])
	assert_float(total).is_between(300.0, 330.0 * 1.02)
	assert_float(r.points[7].y).is_greater(5.0)  # 가운데가 처진다 (현수선)


func test_rope_free_end_falls_and_lags() -> void:
	var r := VerletRope.new()
	r.reset(Vector2.ZERO, Vector2(200, 0), 10)
	r.pin_tail = false
	for i in 30:
		r.step(1.0 / 60.0, Vector2(i * 6.0, 0), Vector2.ZERO)
	assert_float(r.points[9].y).is_greater(20.0)
	assert_float(r.points[9].x).is_less(r.points[0].x + 200.0)  # 끝이 머리를 늦게 따라옴


func test_links_fill_and_alternate() -> void:
	var d: ChainLinksData = load("res://data/fx/kur_chain_links.tres")
	assert_bool(d.enabled).is_true()
	assert_object(d.atlas).is_not_null()
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var c := ChainLinks.make(host, d, Color.BLACK, Vector2(0, 14))
	c.begin_fly(Vector2.ZERO, Vector2(0, 400))
	for i in 40:
		c.tick(1.0 / 60.0, Vector2.ZERO, Vector2(0, minf(400.0, i * 20.0)), 1.0)
	var n := c.centres().size()
	assert_int(n).is_between(14, d.max_links)  # 400px ÷ (40×0.62) ≈ 16 (+ 처짐)
	assert_int(c._mm.visible_instance_count).is_equal(n)
	assert_int(c.kinds()[1]).is_equal(1)  # 옆면 (헤드리스는 MultiMesh 칸을 안 담아 따로 센다)
	assert_int(c.kinds()[2]).is_equal(0)  # 납작
	assert_int(c.get_child_count()).is_equal(2)  # 그림자 + 고리, 같은 MultiMesh (그리기 2회)


func test_many_cells_fixed_and_by_family() -> void:
	var d: ChainLinksData = (load("res://data/fx/kur_chain_links.tres") as ChainLinksData).duplicate()
	d.many = true
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var c := ChainLinks.make(host, d, Color.BLACK, Vector2(0, 18))
	c.begin_fly(Vector2.ZERO, Vector2(0, 400))
	for i in 30:
		c.tick(1.0 / 60.0, Vector2.ZERO, Vector2(0, 400), 1.0)
	var first := c.kinds().duplicate()
	c.tick(1.0 / 60.0, Vector2.ZERO, Vector2(0, 400), 1.0)
	assert_that(c.kinds().slice(0, 10)).is_equal(first.slice(0, 10))  # 번호로 고정: 틀마다 안 바뀜
	var seen := {}
	for i in first.size():
		var cell := int(first[i])
		assert_bool((d.face_cells if i % 2 == 0 else d.side_cells).has(cell)).is_true()
		seen[cell] = true
	assert_int(seen.size()).is_greater_equal(4)  # 여러 장이 실제로 섞임


func test_switch_entry() -> void:
	var found := false
	for it in TestToggles.items():
		if StringName(it.get("id", &"")) == &"kur_chain_links":
			found = it.get("label") == "사슬 그림" and (it.get("names") as Array).size() == 3 \
				and ((it.get("parts") as Array)[1] as Dictionary).get("prop") == "many"
	assert_bool(found).is_true()


func test_jitter_fixed_per_link_and_hit_shakes() -> void:
	assert_float(ChainLinks._noise(3, 1)).is_equal(ChainLinks._noise(3, 1))
	assert_float(absf(ChainLinks._noise(3, 1))).is_less_equal(1.0)
	assert_bool(ChainLinks._noise(3, 1) != ChainLinks._noise(4, 1)).is_true()
	var d: ChainLinksData = load("res://data/fx/kur_chain_links.tres")
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var c := ChainLinks.make(host, d, Color.BLACK, Vector2(0, 18))
	c.begin_fly(Vector2.ZERO, Vector2(0, 300))
	for i in 30:
		c.tick(1.0 / 60.0, Vector2.ZERO, Vector2(0, 300), 1.0)
	c.begin_bite(Vector2(0, 300))
	for i in 40:
		c.tick(1.0 / 60.0, Vector2.ZERO, Vector2(0, 300), 1.0)
	var before := c.a.points[5]
	c.hit(c.a.points[5])
	c.tick(1.0 / 60.0, Vector2.ZERO, Vector2(0, 300), 1.0)
	assert_float(absf(c.a.points[5].x - before.x)).is_greater(1.0)  # 맞은 자리 줄이 옆으로 출렁
