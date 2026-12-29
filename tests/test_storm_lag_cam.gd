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
	assert_vector(StormLagCam.need(Vector2(-311, 0), Vector2(528, 587), 110.0, 90.0)).is_equal(Vector2.ZERO)
	assert_float(StormLagCam.need(Vector2(-260, 0), Vector2(330, 587), 110.0, 90.0).x).is_equal_approx(-40.0, 0.01)
	assert_float(StormLagCam.need(Vector2(-500, 0), Vector2(330, 587), 110.0, 90.0).x).is_equal_approx(-90.0, 0.01)


## 판정용 화면은 옮긴 몫을 빼고, 눈에 보이는 화면은 그대로.
func test_judging_view_ignores_the_lag() -> void:
	var vp := cam.get_viewport()
	cam.make_current()
	var was := CameraView.rect(vp)
	var settled := CameraView.settled_rect(vp)
	cam.set_meta(CameraView.LAG, PackedVector2Array([Vector2(-60, 0), Vector2(-90, 0)]))
	assert_float(CameraView.rect(vp).position.x).is_equal_approx(was.position.x + 60.0, 0.01)
	assert_float(CameraView.shown_rect(vp).position.x).is_equal_approx(was.position.x, 0.01)
	assert_float(CameraView.settled_rect(vp).position.x).is_equal_approx(settled.position.x + 90.0, 0.01)
	cam.remove_meta(CameraView.LAG)


func test_nothing_is_left_behind_after_the_finale() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	_step(20)
	assert_bool(cam.has_meta(CameraView.LAG)).is_true()
	_step(ceili(_storm().cut_total(1.0) / DT) + 90)
	await get_tree().process_frame
	assert_object(_lag()).is_null()
	assert_bool(cam.has_meta(CameraView.LAG)).is_false()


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
