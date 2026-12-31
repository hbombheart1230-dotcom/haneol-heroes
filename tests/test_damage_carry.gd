extends GdUnitTestSuite
## 정수로 깎이며 사라지던 피해 (39): 갑옷에 맞은 작은 타의 남은 소수를 다음 타가 갚는다 (EnemyDamage.carry).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GRUNT := preload("res://data/enemies/chaser.tres")

var player: Player


func before_test() -> void:
	EnemyAttack.active_windups = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)


func _enemy(mult: float) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = GRUNT
	e.target = player
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.brain = null  # 배율을 시험이 정한다 (update_mult가 다시 셈하지 않게)
	e.health.max = 100000
	e.health.current = 100000
	_set_mult(e, mult)
	return e


func _set_mult(e: Enemy, m: float) -> void:
	e._damage_mult = m
	var mod := HealthModifier.new(EnemyDamage._owed_hit(e), m)
	e.health.modifiers[HealthActionType.Enum.NONE] = mod
	e.health.modifiers[HealthActionType.Enum.KINETIC] = mod


func _lost(e: Enemy) -> int:
	return e.health.max - e.health.current


func test_every_small_hit_counts_on_armor() -> void:
	for mult: float in [0.2, 0.25, 0.3, 0.5, 0.75, 1.3, 1.5]:
		for amount: int in [1, 2, 3, 5, 6, 9, 14, 33]:
			var e := _enemy(mult)
			for i in 200:
				e.health.damage(amount)
				var due := maxf(amount * mult, roundi(amount * mult)) * (i + 1)  # 올림으로 얻던 덤은 그대로
				assert_float(absf(_lost(e) - due)).override_failure_message("×%s, 한 타 %d, %d번째" % [mult, amount, i + 1]).is_less(0.6 + mult)


## 어느 타도 예전보다 덜 주지 않는다 (0장도): 섞어 쳐도 하나하나 반올림한 합 아래로 안 간다.
func test_nobody_gets_weaker_than_plain_rounding() -> void:
	var e := _enemy(0.25)
	var was := 0
	for i in 60:
		var amount: int = [10, 1, 14, 3, 5, 2, 11][i % 7]
		was += roundi(amount * 0.25)
		e.health.damage(amount)
		assert_int(_lost(e)).is_greater_equal(was - 1)
	assert_int(_lost(e)).is_greater(was)  # 사라지던 1짜리 타가 이제 센다


func test_plain_grunt_is_untouched() -> void:
	var e := _enemy(1.0)
	for amount: int in [7, 1, 12, 3]:
		var was := e.health.current
		e.health.damage(amount)
		assert_int(was - e.health.current).is_equal(amount)
	assert_float(e._damage_owed).is_equal(0.0)


func test_debt_waits_through_invulnerable_and_follows_a_new_mult() -> void:
	var e := _enemy(0.25)
	e.health.damage(1)  # 0.25를 빚진다
	assert_int(_lost(e)).is_equal(0)
	_set_mult(e, 0.0)
	for i in 20:
		e.health.damage(50)
	assert_int(_lost(e)).is_equal(0)  # 무적은 그대로 무적
	_set_mult(e, 0.25)
	e.health.damage(1)  # 빚이 없으면 0이 되는 타: 무적을 지나온 빚이 갚아 준다
	assert_int(_lost(e)).is_equal(1)
	assert_float(e._damage_owed).is_equal_approx(-0.5, 0.001)


func test_real_mult_change_keeps_the_debt() -> void:  # update_mult가 새로 만드는 보정에도 빚이 실린다
	var e := _enemy(1.0)
	e.brain = EnemyBrain.new(Enemy.AI, GRUNT.behaviour, 1, true)
	e.affix = EliteAffixData.new()
	e.affix.damage_taken_mult = 0.25
	e._damage_owed = 0.5
	EnemyDamage.update_mult(e)
	assert_float(e._damage_mult).is_equal_approx(0.25, 0.001)
	assert_int((e.health.modifiers[HealthActionType.Enum.NONE] as HealthModifier).incrementer).is_equal(2)


func test_the_last_hit_leaves_nothing() -> void:
	var e := _enemy(0.25)
	e.health.current = 5
	e.health.damage(1)
	assert_int((e.health.modifiers[HealthActionType.Enum.NONE] as HealthModifier).incrementer).is_equal(1)  # 갚을 것이 있는 채로 쓰러진다
	e.health.damage(400)
	assert_bool(e.health.is_dead()).is_true()
	assert_float(e._damage_owed).is_equal(0.0)
	assert_int((e.health.modifiers[HealthActionType.Enum.NONE] as HealthModifier).incrementer).is_equal(0)


## 갚느라 올림으로 조금 더 준 다음 타도 제 몫보다 덜 주지 않는다 (독립 검토 12-31: 1, 1, 10이 0, 1, 2가 되던 것).
func test_no_single_hit_gives_less_than_before() -> void:
	var e := _enemy(0.25)
	for a: int in [1, 1, 10, 3, 1, 7, 2, 14, 1, 1, 5]:
		var had := _lost(e)
		e.health.damage(a)
		assert_int(_lost(e) - had).override_failure_message(str(a)).is_greater_equal(roundi(a * 0.25))
