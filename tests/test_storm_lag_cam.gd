extends StormShadowWorld
## 칼바람 도중 떠나면 화면이 시전 자리 쪽으로 조금 덜 따라간다 (37 시험판, StormLagCam).

var cam: Camera2D
var edge := 2000.0  ## 크게: 늘 끝까지 옮긴다


func before_test() -> void:
	super()
	cam = Camera2D.new()
	player.add_child(cam)
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	fb.camera = cam
	Feedback.instance = fb


func after_test() -> void:
	super()
	Feedback.instance = null


func _lag() -> StormLagCam:
	return cam.get_node_or_null(StormLagCam.NODE) as StormLagCam


## 게임 한 틱 + 카메라 한 틀.
func _step(n: int, stick := Vector2.RIGHT) -> float:
	var jump := 0.0
	for i in n:
		_tick(stick)
		var was := cam.position
		if _lag() and not _lag().is_queued_for_deletion():
			_lag().margin = edge
			_lag()._process(DT)
		jump = maxf(jump, was.distance_to(cam.position))
	return jump


func test_camera_hangs_back_until_the_finale_then_returns_smoothly() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	var jump := _step(40)
	assert_float(cam.position.x).is_equal_approx(-_storm().look.shadow.cam_px, 0.5)
	jump = maxf(jump, _step(ceili(_storm().cut_total(1.0) / DT)))
	assert_vector(cam.position).is_equal(Vector2.ZERO)
	assert_float(jump).override_failure_message("한 틀 %.1fpx" % jump).is_less(16.0)


## 그림자가 화면 안에 넉넉하면 안 움직이고 (펼친 폴드), 좁으면 모자란 만큼만, 많아야 90.
func test_moves_only_as_much_as_the_shadow_needs() -> void:
	assert_vector(StormLagCam.need(Vector2(-311, 0), Vector2(528, 587), 110.0, Vector2(90, 230))).is_equal(Vector2.ZERO)
	assert_float(StormLagCam.need(Vector2(-260, 0), Vector2(330, 587), 110.0, Vector2(90, 230)).x).is_equal_approx(-40.0, 0.01)
	assert_float(StormLagCam.need(Vector2(-500, 0), Vector2(330, 587), 110.0, Vector2(90, 230)).x).is_equal_approx(-90.0, 0.01)
	assert_vector(StormLagCam.need(Vector2(0, -600), Vector2(330, 587), 110.0, Vector2(90, 230))).is_equal_approx(Vector2(0, -123), Vector2(0.01, 0.01))  # 뒤로 멀리 달아나도 그림자가 화면 안
	assert_float(StormLagCam.need(Vector2(0, -900), Vector2(330, 587), 110.0, Vector2(90, 230)).y).is_equal_approx(-230.0, 0.01)


## 영웅이 지도 끝에 막힌 화면에서 달려도 모자란 만큼 화면이 옮겨 간다 (영웅이 아니라 막힌 화면에서부터 셈).
func test_pull_counts_from_the_held_view_at_the_map_edge() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	_step(1)
	var half := CameraView.half(cam.get_viewport(), cam)
	cam.limit_right = roundi(player.global_position.x - 50.0 + half.x)
	cam.limit_left = cam.limit_right - 4000
	_lag().limit = Vector2(40.0, 40.0)
	_lag().run.center = player.global_position + Vector2(-200, 0)  # 시전 자리는 왼쪽, 영웅은 오른쪽 끝
	_lag()._process(1.0)
	assert_float(CameraView.held(cam, half, player.global_position + cam.position).x).is_equal_approx(player.global_position.x - 90.0, 1.0)


func test_standing_still_never_moves_the_camera() -> void:
	_cast()
	_step(60, Vector2.ZERO)
	assert_object(_lag()).is_null()
	assert_vector(cam.position).is_equal(Vector2.ZERO)


func test_a_new_dash_or_a_hit_lets_go_at_once() -> void:
	for how: String in ["dash", "hit"]:
		before_test()
		_cast()
		_ticks(6, Vector2.ZERO)
		_step(20)
		assert_float(cam.position.length()).is_greater(50.0)
		if how == "dash":
			assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
		else:
			player.hurt.emit(1)
		_step(ceili(0.26 / DT) + 1)  # 끝까지(옆 90·위아래 230) 잡았어도 0.25초 안에
		assert_vector(cam.position).override_failure_message(how).is_equal(Vector2.ZERO)


func test_slump_camera_takes_over() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	_step(20)
	assert_bool(StormLagCam.hand_over(cam)).is_true()
	assert_object(_lag()).is_null()
	assert_bool(StormLagCam.hand_over(cam)).is_false()


## 위로 겨누고 위로 멀리 달려 나가면 뒤에 남은 그림자를, 아래로 달아나면 앞의 칼바람을 잡는다.
func test_running_ahead_keeps_the_shadow_in_view() -> void:
	var half := Vector2(330, 587)
	var most := Vector2(90, 230)
	var storm := Vector2(0, -260)
	assert_float(StormLagCam.both(Vector2(0, 600), storm, half, 110.0, most).y).is_equal_approx(123.0, 0.01)
	assert_float(StormLagCam.both(Vector2(0, -300), storm, half, 110.0, most).y).is_equal_approx(-83.0, 0.01)
	assert_vector(StormLagCam.both(Vector2(0, 100), storm, half, 110.0, most)).is_equal(Vector2.ZERO)
