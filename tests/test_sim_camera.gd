extends GdUnitTestSuite
## 빠른 시뮬 카메라 (12-16): 자동 조작이 장면 카메라 따라가기를 물리 틱에 맞춘다 (게임 장면 자체는 그리기 프레임 그대로 = 폰).


func test_steady_moves_follow_to_physics_tick() -> void:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var cam := Camera2D.new()
	root.add_child(cam)
	cam.make_current()
	assert_int(cam.process_callback).is_equal(Camera2D.CAMERA2D_PROCESS_IDLE)
	SimCamera.steady(root)
	assert_int(cam.process_callback).is_equal(Camera2D.CAMERA2D_PROCESS_PHYSICS)


func test_game_scene_camera_stays_on_draw_frames() -> void:
	var text := FileAccess.get_file_as_string("res://scenes/main.tscn")
	assert_bool(text.contains("process_callback")).is_false()  # 폰: 기본(그리기 프레임) 그대로


func test_steady_without_camera_is_quiet() -> void:
	SimCamera.steady(null)
	var n: Node = auto_free(Node.new())
	SimCamera.steady(n)  # 트리 밖
