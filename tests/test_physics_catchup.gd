extends GdUnitTestSuite
## 밀린 물리 따라잡기 (PhysicsCatchup, 끊김 12-13): 파일 값 3 (12-18 사용자 Fold 7 "조금 나은 거 같네", 20.14부터; 스위치에 4 남김), 시뮬·시험(headless)과 빨리 돌리는 봇은 엔진 값을 안 건드린다.
## 숫자는 데이터에서 읽는다 (기준 4절).


func test_file_value_is_three() -> void:
	var d := load(PhysicsCatchup.PATH) as PhysicsCatchup
	assert_int(d.max_steps).is_equal(3)
	assert_int(d.max_steps).is_less(int(ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame", 8)))


func test_wants_only_on_screen_at_base_speed() -> void:
	assert_bool(PhysicsCatchup.wants(false, PhysicsCatchup.BASE_TICKS)).is_true()
	assert_bool(PhysicsCatchup.wants(true, PhysicsCatchup.BASE_TICKS)).is_false()  # 시뮬·시험
	assert_bool(PhysicsCatchup.wants(false, PhysicsCatchup.BASE_TICKS * 4)).is_false()  # 빨리 돌리는 봇 (화면 있음)


func test_headless_apply_keeps_engine_value() -> void:
	var before := Engine.max_physics_steps_per_frame
	assert_bool(PhysicsCatchup.apply()).is_false()  # 시험은 headless
	assert_int(Engine.max_physics_steps_per_frame).is_equal(before)


func test_put_sets_engine_value() -> void:
	var before := Engine.max_physics_steps_per_frame
	var d := load(PhysicsCatchup.PATH) as PhysicsCatchup
	assert_bool(PhysicsCatchup.put(d)).is_true()
	assert_int(Engine.max_physics_steps_per_frame).is_equal(d.max_steps)
	assert_bool(PhysicsCatchup.put(null)).is_false()
	assert_int(Engine.max_physics_steps_per_frame).is_equal(d.max_steps)
	Engine.max_physics_steps_per_frame = before
	PhysicsCatchup.forget()


## 12-18 시험 스위치 '따라잡기 상한': 예전 4를 고르면 4, 기본(지금 3)이면 3으로 돌아온다.
func test_toggle_switches_cap() -> void:
	var d := load(PhysicsCatchup.PATH) as PhysicsCatchup
	assert_bool(TestToggles.force(&"physics_catchup", 0)).is_true()
	assert_int(d.max_steps).is_equal(4)
	TestToggles.force(&"physics_catchup", 1)
	assert_int(d.max_steps).is_equal(3)
	TestToggles.restore_all()
	GameSettings.test_toggles.erase("physics_catchup")


## 12-18 4타 끊김: 깊은 멈춤(time_scale ≤ 0.1) 동안 걸음 최대 2, 그 밖은 파일 값.
func test_steps_for_deep_freeze_only() -> void:
	var d := PhysicsCatchup.new()
	d.max_steps = 3
	assert_int(PhysicsCatchup.steps_for(d, 1.0)).is_equal(3)
	assert_int(PhysicsCatchup.steps_for(d, 0.2)).is_equal(3)
	assert_int(PhysicsCatchup.steps_for(d, 0.1)).is_equal(2)
	assert_int(PhysicsCatchup.steps_for(d, 0.05)).is_equal(2)
	d.max_steps = 1
	assert_int(PhysicsCatchup.steps_for(d, 0.05)).is_equal(1)  # 원래 값보다 늘리지 않는다
	d.max_steps = 3
	d.freeze_steps = 0
	assert_int(PhysicsCatchup.steps_for(d, 0.05)).is_equal(3)  # 0 = 끔


func test_file_freeze_values() -> void:
	var d := load(PhysicsCatchup.PATH) as PhysicsCatchup
	assert_int(d.freeze_steps).is_equal(2)
	assert_float(d.freeze_scale).is_equal_approx(0.1, 0.0001)


## GameTime 멈춤이 걸리면 2, 풀리면(reset) 파일 값으로. 판 시작에 넣지 않았으면(headless 등) 건드리지 않는다.
func test_game_time_stop_follows() -> void:
	var before := Engine.max_physics_steps_per_frame
	var d := PhysicsCatchup.new()
	d.max_steps = 3
	PhysicsCatchup.forget()
	GameTime.reset()
	Engine.max_physics_steps_per_frame = 7
	GameTime.stop(get_tree(), 0.2, 0.05, 0.0, true)
	assert_int(Engine.max_physics_steps_per_frame).is_equal(7)  # 넣은 값 없음 → 그대로
	GameTime.reset()
	PhysicsCatchup.put(d)
	GameTime.stop(get_tree(), 0.2, 0.05, 0.0, true)
	assert_int(Engine.max_physics_steps_per_frame).is_equal(2)
	GameTime.reset()
	assert_int(Engine.max_physics_steps_per_frame).is_equal(3)
	GameTime.stop(get_tree(), 0.2, 0.5, 0.0, true)  # 얕은 느림은 그대로
	assert_int(Engine.max_physics_steps_per_frame).is_equal(3)
	GameTime.reset()
	PhysicsCatchup.forget()
	Engine.max_physics_steps_per_frame = before
