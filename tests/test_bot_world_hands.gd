extends GdUnitTestSuite
## 봇 23 후보 둘 (12-26): 물결 정예에게 칼바람 (BotEliteStorm), 붙은 통을 알아채는 시간 (BotKegSee). 기본은 꺼짐.

var _p: Dictionary


func before_test() -> void:
	_p = BotHands.P
	BotHands.P = BotProfile.of("human")
	BotHands.P["react"] = [0.3, 0.3]
	BotEliteStorm.reset()
	BotKegSee.reset()


func after_test() -> void:
	BotHands.P = _p
	BotEliteStorm.reset()
	BotKegSee.reset()


func test_off_by_default() -> void:
	assert_bool(BotEliteStorm.ON).is_equal(OS.get_environment("HH_BOT_STORM") == "1")
	assert_bool(BotKegSee.ON).is_equal(OS.get_environment("HH_BOT_KEG") == "1")


func _foe(at: Vector2, elite: bool) -> Enemy:
	var e := auto_free(Enemy.new()) as Enemy
	e.data = EnemyData.new()
	e.data.is_elite = elite
	e.health = auto_free(Health.new()) as Health
	add_child(e.health)
	e.global_position = at
	return e


func test_nearest_elite_ignores_grunts_and_far_ones() -> void:
	var grunt := _foe(Vector2(10, 0), false)
	var near := _foe(Vector2(80, 0), true)
	var far := _foe(Vector2(300, 0), true)
	assert_object(BotEliteStorm.nearest_elite([grunt, far, near], Vector2.ZERO, 200.0)).is_same(near)
	assert_object(BotEliteStorm.nearest_elite([grunt, far], Vector2.ZERO, 200.0)).is_null()
	assert_object(BotEliteStorm.nearest_elite([near], Vector2.ZERO, -1.0)).is_null()  # 멀리 쏘는 4번 (순신이 아님)


func test_lit_keg_is_noticed_after_the_persons_reaction() -> void:
	var k := auto_free(PowderKegs.new(PowderKegData.new())) as PowderKegs
	k.plan.add(Vector2.ZERO)
	var at := Vector2(50, 0)
	assert_vector(BotKegSee.flee(k, at, 20.0, 1.0)).is_equal(Vector2.ZERO)  # 안 붙음
	k.plan.fuse[0] = 0.45
	assert_vector(BotKegSee.flee(k, at, 20.0, 2.0)).is_equal(Vector2.ZERO)  # 막 붙음
	assert_vector(BotKegSee.flee(k, at, 20.0, 2.29)).is_equal(Vector2.ZERO)
	assert_vector(BotKegSee.flee(k, at, 20.0, 2.31)).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	assert_vector(BotKegSee.flee(k, Vector2(500, 0), 20.0, 2.31)).is_equal(Vector2.ZERO)  # 둘레 밖
	k.plan.fuse[0] = -1.0
	BotKegSee.flee(k, at, 20.0, 3.0)
	k.plan.fuse[0] = 0.45  # 다시 붙으면 새로 알아채야 한다
	assert_vector(BotKegSee.flee(k, at, 20.0, 9.0)).is_equal(Vector2.ZERO)
