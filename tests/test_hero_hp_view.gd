extends GdUnitTestSuite
## 영웅 체력 표시 (F6): 발밑 띠는 맞았을 때·반 아래일 때만, 회복은 천천히 차오름, 30% 아래 가장자리는 먹색 숨쉬기 (붉은 색 금지).


func _view() -> HpViewState:
	return HpViewState.new(HeroHpViewData.new())


func test_bar_hidden_at_full_health_and_shown_briefly_after_a_hit() -> void:
	var v := _view()
	v.tick(0.1, 100, 100)
	assert_float(v.bar_alpha()).is_less(1.0)  # 처음엔 안 보인다 (아직 안 바뀜)
	v.since_for_test(99.0)
	assert_float(v.bar_alpha()).is_equal(0.0)
	v.tick(0.016, 80, 100)  # 맞음
	assert_float(v.bar_alpha()).is_equal(1.0)
	for i in 400:
		v.tick(0.016, 80, 100)  # 6.4초 지남
	assert_float(v.bar_alpha()).is_equal(0.0)  # 흐려져 사라짐 (80%라 반 위)


func test_bar_always_shown_below_half() -> void:
	var v := _view()
	v.tick(0.016, 100, 100)
	v.tick(0.016, 40, 100)
	for i in 600:
		v.tick(0.016, 40, 100)
	assert_float(v.bar_alpha()).is_equal(1.0)


func test_heal_fills_up_visibly_instead_of_snapping() -> void:
	var v := _view()
	v.tick(0.016, 40, 100)
	v.tick(0.016, 40, 100)
	v.tick(0.016, 50, 100)  # 물결 10% 회복
	assert_float(v.shown).is_less(0.5)  # 한 번에 안 차고
	assert_float(v.ratio).is_equal_approx(0.5, 0.0001)
	for i in 10:
		v.tick(0.016, 50, 100)
	assert_float(v.shown).is_between(0.4, 0.5)
	for i in 60:
		v.tick(0.016, 50, 100)
	assert_float(v.shown).is_equal_approx(0.5, 0.0001)  # 차오른 뒤


func test_edge_only_below_low_threshold_and_breathes() -> void:
	var v := _view()
	for i in 200:
		v.tick(0.016, 31, 100)
	assert_float(v.edge_alpha()).is_equal(0.0)  # 30% 이상은 없다
	var vals: Array[float] = []
	for i in 300:
		v.tick(0.016, 10, 100)
		vals.append(v.edge_alpha())
	assert_float(vals.max()).is_greater(vals.min() + 0.05)  # 숨 쉬듯 오르내림
	var d := v.data
	assert_float(vals.max()).is_less_equal(d.edge_alpha_max + 0.0001)  # 예고를 가리지 않게 상한
	for i in 200:
		v.tick(0.016, 80, 100)
	assert_float(v.edge_alpha()).is_equal(0.0)  # 회복하면 꺼진다


func test_colors_are_never_red_ink() -> void:
	var d := HeroHpViewData.get_default()
	for c in [d.edge_color, d.fill]:
		assert_bool(c.r > c.g * 1.6 and c.r > 0.4).override_failure_message(str(c)).is_false()
	assert_float(d.edge_color.r).is_less(0.2)  # 먹색


func test_main_scene_has_both_pieces_wired_to_the_player() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	var bar := main.get_node("HeroHpBar") as HeroHpBar
	var edge := main.get_node("HUD/LowHpVignette") as LowHpVignette
	assert_object(bar.player).is_equal(main.get_node("Player"))
	assert_object(edge.player).is_equal(main.get_node("Player"))
	assert_int(edge.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
