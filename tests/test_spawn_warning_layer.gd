extends GdUnitTestSuite
## 적 출현 예고(SpawnWarning)는 무대 바닥(Arena, z 0) 위에 보여야 한다: z가 0보다 낮으면 바닥에 묻힌다 (2026-11-29 캡처로 확인).
## 적 몸 아래에 깔리도록 EnemySpawner의 맨 앞 자식으로 둔다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func test_warnings_are_above_the_floor_under_enemies_in_spawn_order() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	sp.add_child(e)
	e.set_physics_process(false)
	sp.warn_spawn(SOLDIER, Vector2(100, 0), false, 0.0)
	sp.warn_spawn(SOLDIER, Vector2(200, 0), false, 0.5)
	var w0 := sp.get_child(0) as SpawnWarning
	var w1 := sp.get_child(1) as SpawnWarning
	assert_object(w0).is_not_null()
	assert_object(w1).is_not_null()
	assert_float(w0.position.x).is_equal(100.0)  # 예고끼리는 만든 순서
	assert_float(w1.position.x).is_equal(200.0)
	for w: SpawnWarning in [w0, w1]:
		assert_int(w.z_index).is_equal(0)  # 바닥(z 0) 아래도(-1), 적 몸 위도(1) 아니다
		assert_bool(w.z_as_relative).is_true()
		assert_int(w.get_index()).is_less(e.get_index())  # 같은 z에서 먼저 그린다 = 적 몸 아래
	assert_int(e.z_index).is_equal(0)
