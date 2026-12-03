extends GdUnitTestSuite
## TickDelay: '몇 초 뒤 한 번'을 물리 틱으로 (SceneTree 타이머는 판 시각을 손으로 굴리는 시뮬에서 안 돎, sim_parity_12-03 #2·#5).


## 손으로 틱만 굴려도 (프레임 없이) 정한 시각에 딱 한 번 부른다 — 시뮬 SimWorld.tick_world와 같은 길.
func test_fires_once_by_hand_ticks() -> void:
	var host := auto_free(Node.new()) as Node
	add_child(host)
	var calls := [0]
	var d := TickDelay.after(host, 0.5, func() -> void: calls[0] += 1)
	d.set_physics_process(false)  # 시뮬처럼 엔진 틱 없이
	assert_bool(d.is_in_group(TickDelay.GROUP)).is_true()
	for i in 29:
		d.tick(1.0 / 60.0)
	assert_int(calls[0]).is_equal(0)
	d.tick(1.0 / 60.0)
	d.tick(1.0 / 60.0)
	assert_int(calls[0]).is_equal(1)
	d.tick(1.0)  # 지우기는 프레임 끝: 그 사이 또 불려도 한 번만
	assert_int(calls[0]).is_equal(1)
	assert_bool(d.is_in_group(TickDelay.GROUP)).override_failure_message("부른 뒤엔 시뮬이 더 굴리지 않게 무리에서 빠짐").is_false()


## 게임: 물리 프레임으로 스스로 돈다.
func test_fires_in_game_frames() -> void:
	var host := auto_free(Node.new()) as Node
	add_child(host)
	var calls := [0]
	TickDelay.after(host, 0.05, func() -> void: calls[0] += 1)
	for i in 12:
		await get_tree().physics_frame
	assert_int(calls[0]).is_equal(1)


## 트리 밖 부모면 아무것도 안 한다.
func test_outside_tree_is_noop() -> void:
	var host := auto_free(Node.new()) as Node
	assert_object(TickDelay.after(host, 0.1, func() -> void: pass)).is_null()


## 시뮬 틱 목록이 무리를 굴린다 (겹물결·벽꽝이 시뮬에서 사라지지 않게).
func test_sim_world_ticks_group() -> void:
	var src := FileAccess.get_file_as_string("res://tests/sim_world.gd")
	assert_bool(src.contains("TickDelay.GROUP")).is_true()
	for path in ["res://scripts/heroes/yi_sun_sin/haeryong_skill.gd", "res://scripts/combat/boss_binds.gd"]:
		var s := FileAccess.get_file_as_string(path)
		assert_bool(s.contains("create_timer")).override_failure_message(path).is_false()
		assert_bool(s.contains("TickDelay.after")).override_failure_message(path).is_true()
