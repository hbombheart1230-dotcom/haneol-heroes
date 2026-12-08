extends GdUnitTestSuite
## 적끼리 맞기 (FriendlyFire·FriendlyFireData): 적 탄이 날아가다 다른 적을 맞힌다 — 쏜 적·같은 무리·우두머리는 빼고, 피해는 비율.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func before_test() -> void:
	FriendlyFire.clear_cache()


func _enemy(pos: Vector2, hp: int = 999) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = hp
	e.health.current = hp
	return e


func _arrow(shooter: Enemy, at: Vector2, traveled: float) -> EnemyArrow:
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.shooter = shooter
	a.damage = 20
	a.radius = 14.0
	a.direction = Vector2.RIGHT
	a.visual_scale = 1.6  # 우두머리·두목 큰 탄
	add_child(a)
	a.global_position = at
	a.traveled = traveled
	return a


func _data(mult: float = 0.5) -> FriendlyFireData:
	var d := FriendlyFireData.new()
	d.damage_mult = mult
	d.arm_px = 70.0
	return d


func test_shot_hits_another_enemy_for_a_share_of_damage_and_stops() -> void:
	var shooter := _enemy(Vector2(-300, 0))
	var mate := _enemy(Vector2(0, 0))
	var a := _arrow(shooter, Vector2(5, 0), 300.0)
	assert_bool(FriendlyFire.check(a, _data())).is_true()
	assert_int(mate.health.current).is_equal(999 - 10)
	assert_int(shooter.health.current).is_equal(999)


func test_not_before_arming_distance_and_never_the_shooter() -> void:
	var shooter := _enemy(Vector2(0, 0))
	var mate := _enemy(Vector2(40, 0))
	assert_bool(FriendlyFire.check(_arrow(shooter, Vector2(40, 0), 40.0), _data())).is_false()  # 아직 70px 전
	assert_int(mate.health.current).is_equal(999)
	assert_bool(FriendlyFire.check(_arrow(shooter, Vector2(0, 0), 300.0), _data())).is_false()  # 쏜 적 자신
	assert_int(shooter.health.current).is_equal(999)


func test_zero_mult_turns_it_off_and_far_enemies_are_missed() -> void:
	var shooter := _enemy(Vector2(-300, 0))
	var mate := _enemy(Vector2(0, 0))
	assert_bool(FriendlyFire.check(_arrow(shooter, Vector2(0, 0), 300.0), _data(0.0))).is_false()
	assert_bool(FriendlyFire.check(_arrow(shooter, Vector2(0, 200), 300.0), _data())).is_false()
	assert_int(mate.health.current).is_equal(999)


func test_same_formation_is_skipped() -> void:
	var shooter := _enemy(Vector2(-300, 0))
	var mate := _enemy(Vector2(0, 0))
	var f := FormationBrain.new(FormationData.new(), null, Vector2.ZERO, Vector2.DOWN)
	shooter.formation = f
	mate.formation = f
	assert_bool(FriendlyFire.check(_arrow(shooter, Vector2(0, 0), 300.0), _data())).is_false()
	mate.formation = null
	assert_bool(FriendlyFire.check(_arrow(shooter, Vector2(0, 0), 300.0), _data())).is_true()


func test_default_data_loads_from_tres() -> void:
	var d := FriendlyFireData.get_default()
	assert_str(d.resource_path).is_equal(FriendlyFireData.PATH)
	assert_float(d.damage_mult).is_greater(0.0)


func test_ordinary_shots_never_hit_allies() -> void:
	var shooter := _enemy(Vector2(-300, 0))
	var mate := _enemy(Vector2(0, 0))
	var a := _arrow(shooter, Vector2(0, 0), 300.0)
	a.visual_scale = 1.0  # 졸병 화살·총탄
	assert_bool(FriendlyFire.check(a, _data())).is_false()
	a.visual_scale = 1.3  # 정예도 아님
	assert_bool(FriendlyFire.check(a, _data())).is_false()
	assert_int(mate.health.current).is_equal(999)


func test_ordinary_chance_lets_some_small_shots_hit() -> void:
	var shooter := _enemy(Vector2(-300, 0))
	_enemy(Vector2(0, 0))
	var d := _data()
	d.ordinary_chance = 1.0
	var a := _arrow(shooter, Vector2(0, 0), 300.0)
	a.visual_scale = 1.0
	assert_bool(FriendlyFire.check(a, d)).is_true()
	d.ordinary_chance = 0.0
	var b := _arrow(shooter, Vector2(0, 0), 300.0)
	b.visual_scale = 1.0
	assert_bool(FriendlyFire.check(b, d)).is_false()
