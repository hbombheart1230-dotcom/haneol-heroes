extends GdUnitTestSuite
## 영웅 체력 표시 (F6): 발밑 띠는 맞았을 때·반 아래일 때만, 회복은 천천히 차오름, 25% 아래 가장자리는 붓 먹 번짐 숨쉬기 (붉은 색 금지, 12-21 경계 30→25%).


## main 장면을 붙이는 시험이 있어 시작 화면·여는 영상을 본 것으로 둔다. 안 그러면 시험은 다 통과해도 Godot이 끝나지 않았다
## (2026-12-02 클라우드 60분 시간 초과; 짐작: headless에서 여는 영상이 종료를 막음).
func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()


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
	assert_float(v.edge_alpha()).is_equal(0.0)  # 경계(25%) 이상은 없다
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
	assert_float(d.edge_color.g).is_greater(0.6)  # 한지 금빛 (16.1 안 '다': 먹색은 어두운 바닥에서 안 보였다)


func test_main_scene_has_both_pieces_wired_to_the_player() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	var bar := main.get_node("HeroHpBar") as HeroHpBar
	var edge := main.get_node("Arena/LowHpVignette") as LowHpVignette
	assert_object(bar.player).is_equal(main.get_node("Player"))
	assert_object(edge.player).is_equal(main.get_node("Player"))


## 가장자리 어두움은 화면 위(HUD)가 아니라 바닥 위·무대 장치(Arena/StageHazards: 포격선 예고 채움 등) 바로 아래:
## 적 예고·무대 장치 예고·적·영웅·효과가 모두 그 위에 그려진다 (예고를 가리지 않음).
func test_edge_sits_above_the_floor_and_below_hazard_telegraphs_even_after_a_hop() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	add_child(main)
	var arena := main.get_node("Arena") as Arena
	var edge := main.get_node("Arena/LowHpVignette")
	assert_bool(edge.get_parent() is CanvasLayer).is_false()  # 화면 위 층이 아님
	assert_object(edge.get_parent()).is_equal(arena)
	assert_int(edge.z_index).is_equal(0)
	assert_int(edge.get_index()).is_equal(arena.hazards.get_index() - 1)  # 무대 장치 바로 아래
	assert_int(edge.get_index()).is_greater(arena.props.get_index())  # 바닥·소품 위
	# 구역을 옮겨 무대 장치를 새로 만들어도 (ZoneHop → hazards.setup) 순서는 그대로
	arena.hazards.setup([])
	assert_int(edge.get_index()).is_equal(arena.hazards.get_index() - 1)
	for n in ["EnemySpawner", "Player", "FxLayer", "EnemyBars", "HeroHpBar"]:
		assert_int(main.get_node(n).get_index()).override_failure_message(n).is_greater(arena.get_index())


func test_values_are_written_in_the_tres_not_only_script_defaults() -> void:
	var txt := FileAccess.get_file_as_string(HeroHpViewData.PATH)
	for key in ["always_below", "hold_time", "offset_y", "size", "low_below", "edge_alpha_max", "edge_depth", "edge_color", "breath_period"]:
		assert_bool(txt.contains(key + " =")).override_failure_message(key).is_true()


func test_hidden_views_do_not_redraw_and_vignette_reuses_its_texture() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	add_child(main)
	var edge := main.get_node("Arena/LowHpVignette") as LowHpVignette
	var bar := main.get_node("HeroHpBar") as HeroHpBar
	await get_tree().process_frame
	assert_float(edge.alpha_now()).is_equal(0.0)  # 가득 찬 체력: 안 보임
	assert_float(bar._last_a).is_equal(0.0)
	var vp := Vector2(720, 1280)
	var b1 := edge._blots(vp, 0.3)
	assert_object(edge._blots(vp, 0.3)).is_same(b1)  # 같은 크기면 다시 만들지 않음
	assert_object(edge._blots(Vector2(800, 600), 0.3)).is_not_same(b1)


## 가장자리는 붓 먹 얼룩 (12-21: 맨 도형·그라디언트 사각형 금지): 얼룩 중심은 모두 화면 밖, 안쪽으로는 깊이쯤만 번져
## 싸움 자리(가운데)는 덮지 않는다. 네 변을 빈틈없이 따라간다.
func test_edge_is_brush_blots_that_stay_at_the_rim() -> void:
	assert_float(HeroHpViewData.get_default().edge_blot_reach).is_less_equal(0.15)  # 가장자리만 (짧은 변의 15% 안)
	var edge := LowHpVignette.new()
	var vp := Vector2(720, 1280)
	var depth := 0.3
	var d := minf(vp.x, vp.y) * depth
	var blots := edge._blots(vp, depth)
	assert_int(blots.size()).is_greater(12)
	var screen := Rect2(Vector2.ZERO, vp)
	var core := screen.grow(-d * 1.15)  # 가운데 싸움 자리
	for b: Array in blots:
		var r := b[0] as Rect2
		assert_bool(screen.has_point(r.get_center())).override_failure_message(str(r)).is_false()
		var reach := r.size.x * 0.5  # 원 얼룩의 반지름
		var p := r.get_center().clamp(core.position, core.end)
		assert_float(p.distance_to(r.get_center())).override_failure_message(str(r)).is_greater(reach)
	for x in range(0, int(vp.x), 40):  # 위 변 빈틈 없음
		var hit := false
		for b: Array in blots:
			var r := b[0] as Rect2
			if r.get_center().distance_to(Vector2(x, 4)) < r.size.x * 0.45:
				hit = true
		assert_bool(hit).override_failure_message("gap at x=%d" % x).is_true()
	edge.free()


## 가장자리는 카메라가 다 움직인 뒤 그리기 직전에 화면에 맞춘다 (_process에서 맞추면 한 프레임 늦어 흔들림 때 가장자리가 깜박임).
func test_edge_syncs_to_the_screen_right_before_drawing() -> void:
	var main: Node = auto_free(load("res://scenes/main.tscn").instantiate())
	add_child(main)
	var edge := main.get_node("Arena/LowHpVignette") as LowHpVignette
	assert_bool(RenderingServer.frame_pre_draw.is_connected(edge._sync_to_screen)).is_true()
	var cam := main.get_node("Player/Camera2D") as Camera2D
	cam.offset = Vector2(18, -12)  # 흔들림이 _process 뒤에 써도
	await get_tree().process_frame
	edge._last_a = 0.5  # 프레임이 지난 뒤에 정한다 (가득 찬 체력이라 _process가 0으로 되돌림)
	edge._sync_to_screen()
	var want := edge.get_viewport().get_canvas_transform().affine_inverse()
	assert_vector(edge.global_position).is_equal_approx(want.origin, Vector2(0.01, 0.01))
