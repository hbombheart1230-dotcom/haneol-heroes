extends GdUnitTestSuite
## 던지는 순간 몸 돌림·걷기 느려짐 정리 (Codex b270cda7): 던지기 느려짐은 더 센 느려짐을 약하게 하지 않고,
## 몸 돌림·느려짐은 대시·구역 넘기(halt)·기술 시전이 한 곳(ThrowHold.clear)으로 끝낸다.
## 다른 느려짐(휘두름·군기·장판)끼리는 예전처럼 나중 것이 정한다, 근접 영웅의 휘두름 느려짐은 기술·구역 넘기가 지우지 않는다
## (2026-12-01: 그걸 바꾸자 한산 순신 sim 접촉 생존이 갈렸다).
const YI := preload("res://data/heroes/yi_sun_sin.tres")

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


func test_throw_does_not_weaken_a_stronger_slow() -> void:
	var p := _player()
	p.slow_for(0.8, 0.6)  # 묶는 화살
	RangedAim.on_throw(p, Vector2.LEFT, SEJONG.attack)  # 던지기 0.75
	assert_float(p._swing_mult).is_equal(0.6)
	assert_bool(p.slowed_below(0.7)).is_true()


func test_other_slows_keep_old_rule_last_one_sets_mult() -> void:
	var p := _player()
	p.slow_for(0.3, 0.5)  # 휘두름
	p.slow_for(0.05, 0.7)  # 군기 (매 틱)
	assert_float(p._swing_mult).is_equal(0.7)  # 예전 그대로
	assert_float(p._swing_left).is_equal(0.3)


func test_skill_cast_keeps_melee_swing_slow() -> void:
	var p := _player()
	p.hero = YI
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = p
	c.kit = YI.kit
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	add_child(c)
	c.set_physics_process(false)
	p.slow_for(0.3, 0.5)  # 순신 휘두름 (던지기 붙잡음 없음)
	c.cast(SkillCaster.Slot.COUNTER)
	assert_bool(p.slowed_below(1.0)).is_true()
	p.halt()
	assert_bool(p.slowed_below(1.0)).is_true()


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
