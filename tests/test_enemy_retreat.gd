extends GdUnitTestSuite
## 물러나 흩어짐 (EnemyRetreat, 사용자 12-05 '가'): 기록상 살아남은 장수는 쓰러뜨려도 죽는 동작 없이 등을 돌려 물러나며 옅어진다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func test_progress_and_offset() -> void:
	assert_float(EnemyRetreat.progress(0, 1.0)).is_equal(0.0)
	assert_float(EnemyRetreat.progress(500, 1.0)).is_equal_approx(0.5, 0.001)
	assert_float(EnemyRetreat.progress(2000, 1.0)).is_equal(1.0)
	assert_float(EnemyRetreat.offset(1.0, 140.0)).is_equal_approx(140.0, 0.01)
	assert_float(EnemyRetreat.offset(0.5, 140.0)).is_greater(70.0)  # 빠르게 출발


func test_only_retreating_commanders() -> void:
	var e := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(0, -200))
	assert_bool(EnemyRetreat.begin(e)).is_false()


func test_retreat_moves_away_fades_and_leaves_count() -> void:
	var d := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	d.defeat_retreat = true
	d.retreat_time = 0.15
	player.global_position = Vector2.ZERO
	var e := sp.spawn_at(d, Vector2(0, -200))
	var before := sp.alive_count()
	e.health.damage(e.health.max * 10)
	assert_bool(e.has_meta(EnemyDeathPose.META)).is_true()
	assert_int(sp.alive_count()).is_less(before)  # 물러나는 몸은 살아 있는 수에서 빠진다
	var start := e.global_position
	await get_tree().create_timer(0.08).timeout
	if is_instance_valid(e):
		assert_float(e.global_position.y).is_less(start.y)  # 영웅(아래) 반대쪽(위)으로
		assert_float(e.sprite.modulate.a).is_less(1.0)
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(e)).is_false()  # 다 옅어지면 사라짐


func test_wakizaka_retreats_with_retreat_banner() -> void:
	var d := load("res://data/enemies/waegun_commander.tres") as EnemyData
	assert_str(d.display_name).is_equal("와키자카 야스하루")
	assert_bool(d.defeat_retreat).is_true()
	assert_str(d.boss_feel.finale_subtitle).is_equal("적장 퇴각")
