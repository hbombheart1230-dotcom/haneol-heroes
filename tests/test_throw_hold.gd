extends GdUnitTestSuite
## 던지는 순간 몸 돌림·걷기 느려짐 정리 (Codex b270cda7): 느려짐은 시간이 남은 것 중 센 쪽이 이기고,
## 몸 돌림·느려짐은 대시·구역 넘기(halt)·기술 시전이 한 곳(ThrowHold.clear)으로 끝낸다.

const SEJONG := preload("res://data/heroes/sejong.tres")


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = SEJONG
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.UP
	return p


func test_weaker_slow_does_not_override_stronger() -> void:
	var p := _player()
	p.slow_for(0.8, 0.6)  # 묶는 화살
	p.slow_for(0.3, 0.75)  # 던지기
	assert_float(p._swing_mult).is_equal(0.6)
	p.slow_for(0.5, 0.9)  # 약한 장판
	assert_float(p._swing_mult).is_equal(0.6)
	assert_bool(p.slowed_below(0.7)).is_true()


func test_stronger_slow_takes_over() -> void:
	var p := _player()
	p.slow_for(0.3, 0.75)
	p.slow_for(0.8, 0.6)
	assert_float(p._swing_mult).is_equal(0.6)
	assert_float(p._swing_left).is_equal(0.8)


func test_hold_keeps_facing_while_walking_then_clears() -> void:
	var p := _player()
	RangedAim.on_throw(p, Vector2.LEFT, SEJONG.attack)
	p.set_move_input(Vector2.DOWN)
	assert_vector(p.facing).is_equal(Vector2.LEFT)  # 던진 쪽을 본 채로 걷는다
	ThrowHold.clear(p)
	assert_bool(p.slowed_below(1.0)).is_false()
	p.set_move_input(Vector2.DOWN)
	assert_vector(p.facing).is_equal(Vector2.DOWN)


func test_halt_clears_hold() -> void:
	var p := _player()
	RangedAim.on_throw(p, Vector2.LEFT, SEJONG.attack)
	p.halt()  # 구역 넘기
	assert_bool(p.slowed_below(1.0)).is_false()
	p.set_move_input(Vector2.DOWN)
	assert_vector(p.facing).is_equal(Vector2.DOWN)


func test_skill_cast_clears_hold() -> void:
	var p := _player()
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = p
	c.kit = SEJONG.kit
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	add_child(c)
	c.set_physics_process(false)
	RangedAim.on_throw(p, Vector2.LEFT, SEJONG.attack)
	c.cast(SkillCaster.Slot.COUNTER)
	assert_bool(p.slowed_below(1.0)).is_false()
	p.set_move_input(Vector2.DOWN)
	assert_vector(p.facing).is_equal(Vector2.DOWN)
