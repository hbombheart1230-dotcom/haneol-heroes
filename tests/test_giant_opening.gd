extends GdUnitTestSuite
## 거인 발 구르기 뒤 빈틈 (12-17 다른 게임 조사 §6·10가지 중 9): 예고 0.9초, 친 뒤 1.5초 받는 피해 1.5배 (GiantOpening).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GIANTS := ["res://data/enemies/tsushima_pirate_chief.tres", "res://data/enemies/yodong_murongxi.tres", "res://data/enemies/cc_frog.tres"]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	BossSim.reset_globals()


func _stomp(d: EnemyData) -> EnemyAttackData:
	var all: Array = d.patterns.duplicate()
	if d.boss_feel and d.boss_feel.giant_form:
		all.append(d.boss_feel.giant_form.stomp)
	for a: EnemyAttackData in all:
		if a.resource_name == "giant_stomp":
			return a
	return null


func test_every_giant_stomp_has_tell_and_opening() -> void:
	for p: String in GIANTS:
		var s := _stomp(load(p) as EnemyData)
		assert_object(s).override_failure_message(p).is_not_null()
		assert_float(s.windup).override_failure_message(p).is_equal_approx(0.9, 0.001)
		assert_object(s.opening).override_failure_message(p).is_not_null()
		assert_float(s.opening.time).is_equal_approx(1.5, 0.001)
		assert_float(s.opening.mult).is_equal_approx(1.5, 0.001)


func test_opening_raises_damage_then_closes() -> void:
	var d := load(GIANTS[0]) as EnemyData
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = player
	EnemyDamage.update_mult(e)  # 보스 틀 체력 배율 등 지금 값부터
	var before := e.damage_mult()
	assert_float(before).is_greater(0.0)
	GiantOpening.on_strike(e, d.patterns[0] as EnemyAttackData)  # 빈틈 없는 공격: 그대로
	assert_bool(GiantOpening.open(e)).is_false()
	GiantOpening.on_strike(e, _stomp(d))
	assert_bool(GiantOpening.open(e)).is_true()
	assert_float(e.damage_mult()).is_equal_approx(before * 1.5, 0.001)
	GiantOpening.tick(e, 1.0)
	assert_bool(GiantOpening.open(e)).is_true()
	GiantOpening.tick(e, 0.6)
	assert_bool(GiantOpening.open(e)).is_false()
	assert_float(e.damage_mult()).is_equal_approx(before, 0.001)
	assert_int(int(e.get_meta(GiantOpening.COUNT))).is_equal(1)
