extends GdUnitTestSuite
## 봇의 장판 눈 (tests/sim_floor.gd): 보이는 지속 장판 위에 REACT초 서 있으면 가장 가까운 밖으로 걷는다.


class Fire extends Node:
	var rect := Rect2(-100, -100, 200, 200)
	func step_danger_at(p: Vector2, _r: float) -> bool:
		return rect.has_point(p)


func _player(at: Vector2) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	p.global_position = at
	return p


func _patch(at: Vector2, r: float) -> GroundPatch:
	var g: GroundPatch = auto_free(GroundPatch.new())
	g.data = GroundPatchData.new()
	g.data.radius = r
	add_child(g)
	g.set_physics_process(false)
	g.global_position = at
	g.add_to_group(GroundPatch.GROUP)
	return g


func test_walks_out_of_slime_after_reaction() -> void:
	var g := _patch(Vector2.ZERO, 110.0)
	var p := _player(Vector2(40, 0))
	var f := SimFloor.new()
	assert_bool(f.escape(p, 0.1)).is_false()  # 아직 못 봄
	assert_bool(f.escape(p, 0.1)).is_false()
	assert_bool(f.escape(p, 0.1)).is_true()  # 0.3초 > 0.25초
	assert_float(p.move_input.x).is_greater(0.9)  # 가장 가까운 밖 = 오른쪽
	assert_vector(f.target).is_equal(Vector2(160, 0))  # 가장자리(120) + MARGIN 40
	p.global_position = Vector2(160, 0)
	assert_bool(f.escape(p, 0.1)).is_true()  # 나온 뒤 버티기 (곧장 다시 들어가지 않게)
	assert_vector(p.move_input).is_equal(Vector2.ZERO)
	assert_bool(f.escape(p, 0.5)).is_true()
	assert_bool(f.escape(p, 0.1)).is_false()  # 버티기 끝
	assert_float(f.inside).is_equal(0.0)
	g.remove_from_group(GroundPatch.GROUP)


func test_exit_stays_inside_the_arena() -> void:
	var g := _patch(Vector2.ZERO, 110.0)
	var p := _player(Vector2(40, 0))
	p.arena_rect = Rect2(-300, -300, 400, 600)  # 오른쪽 x 100에서 막힘
	var f := SimFloor.new()
	assert_bool(f.escape(p, 0.3)).is_true()
	assert_float(absf(p.move_input.x)).is_less(0.5)  # 벽 쪽(오른쪽)이 아니라 위·아래로
	assert_bool(p.arena_rect.has_point(f.target)).is_true()
	g.remove_from_group(GroundPatch.GROUP)


func test_walks_out_of_burning_cells() -> void:
	var z: Fire = auto_free(Fire.new())
	add_child(z)
	z.add_to_group(StepGuard.GROUP)
	var p := _player(Vector2(0, 80))
	var f := SimFloor.new()
	assert_bool(f.escape(p, 0.3)).is_true()
	assert_float(p.move_input.y).is_greater(0.9)  # 아래 가장자리가 가깝다
	z.remove_from_group(StepGuard.GROUP)


func test_off_switch_and_no_floor() -> void:
	var p := _player(Vector2.ZERO)
	var f := SimFloor.new()
	assert_bool(f.escape(p, 1.0)).is_false()  # 장판 없음
	var g := _patch(Vector2.ZERO, 110.0)
	var was := SimFloor.ENABLED
	SimFloor.ENABLED = false
	assert_bool(f.escape(p, 1.0)).is_false()
	SimFloor.ENABLED = true
	assert_bool(f.escape(p, 1.0)).is_true()
	SimFloor.ENABLED = was
	g.remove_from_group(GroundPatch.GROUP)
