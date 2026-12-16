extends GdUnitTestSuite
## 세종 가안 (12-16): 평타·기술 겨눔이 화면 + 여백 안 적만 고른다 (AimView). 수치는 그대로, 끄면 예전 그대로.


func _node(at: Vector2) -> Node2D:
	var n: Node2D = auto_free(Node2D.new())
	add_child(n)
	n.global_position = at
	return n


func test_pick_skips_enemies_outside_the_view() -> void:
	var near_off := _node(Vector2(-300, 0))  # 더 가깝지만 화면 밖
	var far_on := _node(Vector2(0, 450))  # 멀지만 화면 안
	var view := Rect2(Vector2(-200, -600), Vector2(400, 1200))
	assert_object(RangedAim.pick([near_off, far_on], Vector2.ZERO, 600.0, Vector2.ZERO, 0.0, false, view)).is_same(far_on)
	assert_object(RangedAim.pick([near_off, far_on], Vector2.ZERO, 600.0, Vector2.ZERO, 0.0)).is_same(near_off)  # view 없음 = 예전
	assert_object(RangedAim.pick([near_off], Vector2.ZERO, 600.0, Vector2.ZERO, 0.0, false, view)).is_null()


func test_off_when_margin_negative() -> void:
	assert_bool(AimView.rect(self, -1.0).has_area()).is_false()
	assert_bool(AimView.allows(Rect2(), Vector2(99999, 0))).is_true()


func test_settled_rect_follows_target_inside_limits() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	cam.position_smoothing_enabled = true
	cam.limit_left = -1000
	cam.limit_right = 1000
	cam.limit_top = -2000
	cam.limit_bottom = 2000
	add_child(cam)
	cam.make_current()
	cam.global_position = Vector2(100, 50)
	await get_tree().process_frame  # 카메라 목표 자리는 카메라가 한 번 돌아야 갱신
	var v := CameraView.settled_rect(get_viewport())
	assert_vector(v.get_center()).is_equal_approx(Vector2(100, 50), Vector2.ONE)  # 부드럽게 따라가기 전 목표 자리
	cam.global_position = Vector2(990, 0)  # 끝 막힘 안으로
	await get_tree().process_frame
	v = CameraView.settled_rect(get_viewport())
	assert_float(v.end.x).is_equal_approx(1000.0, 1.0)
	var g := AimView.rect(cam, 40.0)
	assert_float(g.size.x).is_equal_approx(v.size.x + 80.0, 0.5)


func test_sejong_turns_it_on() -> void:
	var h := load("res://data/heroes/sejong.tres") as HeroData
	assert_float(h.attack.aim_on_screen_margin).is_greater_equal(0.0)
	assert_float(h.kit.target_on_screen_margin).is_greater_equal(0.0)
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]:
		var o := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(o.attack.aim_on_screen_margin).is_less(0.0)
