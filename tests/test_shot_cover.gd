extends GdUnitTestSuite
## 엄폐물 (ShotCover, EnemyData.blocks_enemy_shots): 신라 큰 나무 방패는 적 탄을 막는다 — 영웅이 뒤로 숨어 징 일제 사격을 피한다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SHIELD := preload("res://data/enemies/silla_boss_shield.tres")
const TRASH := preload("res://data/enemies/chaser.tres")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 600)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func test_shield_blocks_enemy_shots_but_others_do_not() -> void:
	assert_bool(SHIELD.blocks_enemy_shots).is_true()
	var w: Enemy = sp.spawn_at(SHIELD, Vector2(200, 0))
	w.set_physics_process(false)
	var t: Enemy = sp.spawn_at(TRASH, Vector2(-200, 0))
	t.set_physics_process(false)
	assert_bool(w.is_in_group(ShotCover.GROUP)).is_true()
	assert_bool(t.is_in_group(ShotCover.GROUP)).is_false()
	assert_bool(ShotCover.blocks(get_tree(), Vector2(200 - 40, 0), 14.0)).is_true()
	assert_bool(ShotCover.blocks(get_tree(), Vector2(-200, 0), 14.0)).is_false()  # 졸병은 엄폐물 아님
	assert_bool(ShotCover.blocks(get_tree(), Vector2(0, 0), 14.0)).is_false()
	w.health.kill()
	assert_bool(ShotCover.blocks(get_tree(), Vector2(200, 0), 14.0)).is_false()  # 부서진 방패는 못 막음


func test_arrow_stops_at_cover() -> void:
	var w: Enemy = sp.spawn_at(SHIELD, Vector2(200, 0))
	w.set_physics_process(false)
	var a := EnemyArrow.new()
	a.direction = Vector2.RIGHT
	a.speed = 600.0
	a.max_range = 900.0
	a.radius = 14.0
	sp.add_child(a)
	a.global_position = Vector2.ZERO
	a.set_physics_process(false)
	var gone := false
	for i in 30:
		if a.step(1.0 / 60.0):
			gone = true
			break
	assert_bool(gone).is_true()
	assert_float(a.global_position.x).is_less(200.0)  # 방패 몸 앞에서 멈춤
	a.free()
