extends GdUnitTestSuite
## 뜬 몸이 땅에 닿는 순간 (FlyLand, 12-30): 떨어지는 동안 되감아 발부터 닿고, 닿으면 짧게 눌린다. 그림만.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var _was: Variant
var _now := 100.0


func before_test() -> void:
	_was = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now


func after_test() -> void:
	ProjectSettings.set_setting(Switch.SETTING, _was)
	EnemyAttack.clock = Callable()


func test_the_body_opens_then_unwinds_to_its_feet_without_a_jump() -> void:
	var d := AirJuggleData.get_default()
	assert_float(FlyLand.cell(0.0, d.fly_out, d.fly_back)).is_equal(0.0)
	assert_float(FlyLand.cell(d.fly_out, d.fly_out, d.fly_back)).is_equal_approx(1.0, 0.001)
	assert_float(FlyLand.cell(1.0, d.fly_out, d.fly_back)).is_equal_approx(0.0, 0.001)
	var was := 0.0
	for i in 101:
		var now := FlyLand.cell(i / 100.0, d.fly_out, d.fly_back)
		assert_float(absf(now - was)).is_less(0.06)
		was = now


func test_touching_the_ground_presses_once_and_comes_back() -> void:
	var e := _enemy("waegun_gunner_captain")
	assert_vector(FlyLand.squash(e)).is_equal(Vector2.ONE)
	FlyLand.track(e, "idle")  # 날지 않았으면 눌림 없음
	assert_bool(e.has_meta(FlyLand.DOWN)).is_false()
	FlyLand.track(e, "fly")
	FlyLand.track(e, "idle")
	assert_float(FlyLand.squash(e).y).is_less(0.9)
	_now += AirJuggleData.get_default().touch_time + 0.01
	assert_vector(FlyLand.squash(e)).is_equal(Vector2.ONE)
	assert_bool(e.has_meta(FlyLand.DOWN)).is_false()
	FlyLand.track(e, "idle")
	assert_bool(e.has_meta(FlyLand.DOWN)).is_false()


func test_falling_down_after_the_flight_keeps_its_own_motion() -> void:
	var e := _enemy("waegun_gunner_captain")
	FlyLand.track(e, "fly")
	FlyLand.track(e, "down")
	FlyLand.track(e, "idle")
	assert_bool(e.has_meta(FlyLand.DOWN)).is_false()


## 벽에 막혀 남은 높이를 떨어지는 동안은 누르지 않고, 닿을 때 한 번.
func test_a_blocked_flight_presses_only_when_it_reaches_the_ground() -> void:
	var e := _enemy("waegun_gunner_captain")
	e.launch.start(Vector2.RIGHT, 100.0, 0.0, 0.4, 0.0, 60.0)
	e.launch.tick(0.2)
	FlyLand.track(e, "fly")
	e.launch.stop()
	FlyLand.track(e, "idle")
	assert_float(e.launch.lift()).is_greater(0.0)
	assert_bool(e.has_meta(FlyLand.DOWN)).is_false()
	for i in 30:
		e.launch.tick(0.02)
	FlyLand.track(e, "idle")
	assert_bool(e.has_meta(FlyLand.DOWN)).is_true()


## 여러 번 다시 띄워도 떨어지기 전에는 되감지 않는다.
func test_relifts_do_not_unwind_while_rising() -> void:
	var a := EnemyAir.new()
	a.g = 900.0
	a.h = 80.0
	a.vy = 300.0
	a._air_t = 5.0
	assert_float(a.progress()).is_greater(0.8)
	assert_float(a.arc()).is_less_equal(0.5)
	a.vy = -300.0
	assert_float(a.arc()).is_between(0.5, 1.0)


## 3D 몸은 날아간 몫으로 자세를 고른다 (한 자세로 얼지 않게).
func test_the_3d_body_follows_the_flight() -> void:
	var e := _enemy("cc2_mantis")
	var rig: Node = EnemySprite3D.rig_of(e)
	e.launch.start(Vector2.RIGHT, 100.0, 0.04, 0.6, 0.04, 40.0)
	var seen: Array[float] = []
	for i in 12:
		e.launch.tick(0.05)
		if not e.launch.active():
			break
		EnemySprite3D.sync(e, "fly", Vector2.DOWN, false)
		if rig.body_anim() == "idle":
			break
		seen.append(rig._seek)
	assert_int(seen.size()).is_greater(6)
	assert_float(seen.max()).is_greater(0.12)
	assert_float(seen[-1]).is_less(seen.max() - 0.05)
	assert_str(rig.body_anim()).is_equal("idle")  # 닿기 전에 선 자세로 섞기 시작
	assert_bool(e.launch.active()).is_true()


func _enemy(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e
