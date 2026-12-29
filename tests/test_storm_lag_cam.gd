extends StormShadowWorld
## 칼바람 도중 떠나면 화면이 시전 자리 쪽으로 조금 덜 따라간다 (37 시험판, StormLagCam).

var cam: Camera2D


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
		_step(ceili(StormLagCam.QUIT / DT) + 1)
		assert_vector(cam.position).override_failure_message(how).is_equal(Vector2.ZERO)


func test_slump_camera_takes_over() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	_step(20)
	assert_bool(StormLagCam.hand_over(cam)).is_true()
	assert_object(_lag()).is_null()
	assert_bool(StormLagCam.hand_over(cam)).is_false()
