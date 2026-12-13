extends GdUnitTestSuite
## 밀린 물리 따라잡기 (PhysicsCatchup, 끊김 12-13): 파일 값이 시험 스위치 기본과 같고, 시뮬·시험(headless)과 빨리 돌리는 봇은 엔진 값을 안 건드린다.
## 숫자는 데이터에서 읽는다 (기준 4절).


func test_file_value_is_toggle_default() -> void:
	var d := load(PhysicsCatchup.PATH) as PhysicsCatchup
	var it := _toggle()
	assert_bool(it.is_empty()).is_false()
	assert_int(int((it["values"] as Array)[int(it["default"])])).is_equal(d.max_steps)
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


func test_toggle_values_in_range() -> void:
	for v in _toggle()["values"] as Array:  # @export_range(1, 8)
		assert_int(int(v)).is_between(1, 8)


func _toggle() -> Dictionary:
	for it in TestToggles.items():
		if String(it["id"]) == "physics_catchup":
			return it
	return {}
