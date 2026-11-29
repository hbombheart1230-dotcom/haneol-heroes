extends GdUnitTestSuite
## 적 출현 예고(SpawnWarning)는 무대 바닥(Arena, z 0) 위에 보여야 한다: z가 0보다 낮으면 바닥에 묻힌다 (2026-11-29 캡처로 확인).
## 적 몸 아래에 깔리도록 EnemySpawner의 맨 앞 자식으로 둔다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func test_warning_is_above_the_floor_and_under_enemies() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	sp.add_child(e)
	e.set_physics_process(false)
	sp.warn_spawn(SOLDIER, Vector2(100, 0))
	var w := sp.get_child(0) as SpawnWarning
	assert_object(w).is_not_null()  # 먼저 그린다 = 적 몸 아래
	assert_int(w.z_index).is_greater_equal(0)  # 바닥(z 0)에 묻히지 않는다
	assert_bool(w.z_as_relative).is_true()
