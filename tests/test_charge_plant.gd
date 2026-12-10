extends GdUnitTestSuite
## 모으기 박힘 (ChargePlant, 12-09): 모으기 시작에 바로 서고, 놓으면 release_plant초 발 박힘.
## 맞아서 밀리는 반동은 남기고, 한 번만 선다 (매 틱 다시 서지 않음).

const SE := "res://data/heroes/sejong.tres"


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load(SE)
	add_child(p)
	p.set_physics_process(false)
	return p


func test_stop_clears_own_slide_and_plants() -> void:
	var p := _player()
	p._walk_vel = Vector2(200, 0)
	p.velocity = Vector2(200, 0)
	p._glide_left = 0.1
	p.apply_recoil(Vector2(10, 0))
	ChargePlant.stop(p, 0.22, false)
	assert_vector(p.walk_velocity()).is_equal(Vector2.ZERO)
	assert_vector(p.velocity).is_equal(Vector2.ZERO)
	assert_float(p._glide_left).is_equal(0.0)
	assert_float(p._recoil_left).is_equal(0.0)  # 내 휘두름 반동은 지움
	assert_float(p.stand_left).is_equal_approx(0.22, 0.0001)
	assert_bool(p.walk_locked).is_true()


func test_stop_keeps_hurt_recoil_and_longer_stand() -> void:
	var p := _player()
	p._recoil_left = 0.15
	p._recoil_hurt = true  # 맞아서 밀림
	p.stand_left = 0.5  # 칼바람 같은 더 긴 서기
	ChargePlant.stop(p, 0.22, false)
	assert_float(p._recoil_left).is_equal_approx(0.15, 0.0001)
	assert_float(p.stand_left).is_equal_approx(0.5, 0.0001)


func test_on_tick_stops_once() -> void:
	var p := _player()
	p._walk_vel = Vector2(150, 0)
	ChargePlant.on_tick(p, true)
	assert_vector(p.walk_velocity()).is_equal(Vector2.ZERO)
	assert_bool(p.walk_locked).is_true()
	p._walk_vel = Vector2(5, 0)  # 잠긴 뒤엔 다시 세우지 않는다
	ChargePlant.on_tick(p, true)
	assert_vector(p.walk_velocity()).is_equal(Vector2(5, 0))


func test_on_tick_ignores_when_not_charging() -> void:
	var p := _player()
	p._walk_vel = Vector2(150, 0)
	ChargePlant.on_tick(p, false)
	assert_vector(p.walk_velocity()).is_equal(Vector2(150, 0))
	assert_bool(p.walk_locked).is_false()


func test_plant_sec_from_data() -> void:
	assert_float(ChargePlant.plant_sec(null)).is_equal_approx(ChargeScaling.new().release_plant, 0.0001)
	var cs := ChargeScaling.new()
	cs.release_plant = 0.4
	assert_float(ChargePlant.plant_sec(cs)).is_equal_approx(0.4, 0.0001)
	for id in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var d: SkillDef = h.kit.charge
		assert_float(ChargePlant.plant_sec(d.charge_scaling)).override_failure_message(id).is_between(0.1, 0.4)


func _caster(p: Player) -> SkillCaster:
	var c: SkillCaster = SkillCaster.new()
	c.player = p
	c.kit = p.hero.kit
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	add_child(c)
	auto_free(c)
	c.set_physics_process(false)
	return c


## C안 (사용자 12-10): 단추를 누른 첫 0.2초는 반 걸음, 모으기가 되면 딱 멈춤, 떼면 다시 온 걸음.
func test_press_walks_half_then_stops() -> void:
	var p := _player()
	var c := _caster(p)
	var half: float = c.kit.charge.charge_scaling.press_walk
	assert_float(half).is_between(0.05, 0.95)  # 반 걸음 (값은 데이터)
	p.move_input = Vector2.RIGHT
	c.tick(0.016, 0.0)
	assert_float(p.press_walk_mult).is_equal(1.0)
	c.on_press(0, 1.0)
	c.tick(0.016, 1.05)
	assert_float(p.press_walk_mult).is_equal_approx(half, 0.001)
	assert_bool(p.walk_locked).is_false()
	for i in 120:
		PlayerMove.walk(p, 0.016)
	assert_float(p.walk_velocity().length()).is_equal_approx(p.move_speed * half, 1.0)
	c.tick(0.016, 1.3)  # 0.2초 넘음 → 모으기 (상태는 틱 끝에 바뀜)
	c.tick(0.016, 1.32)
	assert_bool(c.is_charging_alive()).is_true()
	assert_bool(p.walk_locked).is_true()
	assert_vector(p.walk_velocity()).is_equal(Vector2.ZERO)  # 딱 멈춤
	assert_float(p.press_walk_mult).is_equal(1.0)


## 짧게 눌렀다 떼면(탭) 배율이 바로 1로 돌아온다.
func test_tap_restores_full_walk() -> void:
	var p := _player()
	var c := _caster(p)
	c.on_press(0, 1.0)
	c.tick(0.016, 1.05)
	assert_float(p.press_walk_mult).is_less(1.0)
	c.on_release(0, 1.1)
	c.tick(0.016, 1.12)
	assert_float(p.press_walk_mult).is_equal(1.0)


## 이동 손가락 몸짓(GESTURE) 누름은 걷는 손가락 자체라 늦추지 않는다.
func test_gesture_press_keeps_full_walk() -> void:
	var p := _player()
	var c := _caster(p)
	c.input.press(0, 1.0, SkillInput.Source.GESTURE)
	c.tick(0.016, 1.05)
	assert_float(p.press_walk_mult).is_equal(1.0)


## 누름 느림과 휘두름·진흙 느림은 겹치지 않고 더 느린 하나만 (Codex 19.1.1).
func test_press_slow_does_not_stack_with_swing_slow() -> void:
	var p := _player()
	p.press_walk_mult = 0.5
	p._swing_left = 0.3
	p._swing_mult = 0.45
	assert_float(PlayerMove.slow_factor(p) * p.press_walk_mult).is_equal_approx(0.45, 0.001)
	p._swing_mult = 0.8
	assert_float(PlayerMove.slow_factor(p) * p.press_walk_mult).is_equal_approx(0.5, 0.001)
	p._swing_left = 0.0
	assert_float(PlayerMove.slow_factor(p)).is_equal(1.0)


## 데이터에 0이 들어와도 누르는 동안 멈추지 않는다 (하한).
func test_press_walk_has_floor() -> void:
	var p := _player()
	var c := _caster(p)
	var cs := ChargeScaling.new()
	cs.press_walk = 0.0
	var keep: ChargeScaling = c.kit.charge.charge_scaling
	c.kit.charge.charge_scaling = cs
	c.on_press(0, 1.0)
	c.tick(0.016, 1.05)
	assert_float(p.press_walk_mult).is_equal_approx(ChargePlant.PRESS_WALK_MIN, 0.001)
	c.kit.charge.charge_scaling = keep
