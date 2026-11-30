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


## 사용자 0.4.4 "바닥 몹 예고는 없애줘": 기본은 그림 끔 (CombatFeelData.spawn_warn_on). 등장 박자(warn_time 뒤)는 그대로라
## 적은 예전과 같은 때 나오고 바닥 먹 번짐만 안 보인다. 켜면 예전처럼 보인다 (되살릴 수 있게).
func test_spawn_warning_art_is_off_by_default_but_timing_stays() -> void:
	var feel := Feedback.feel_data()
	assert_bool(feel.spawn_warn_on).is_false()
	var target := Node2D.new()
	add_child(auto_free(target))
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = target
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.warn_spawn(SOLDIER, Vector2(100, 0), false, 0.0)
	var w := sp.get_child(0) as SpawnWarning
	assert_bool(w.visible).is_false()
	assert_float(w.time).is_equal_approx(0.6, 0.001)  # 박자 그대로 (waves 없을 때 기본 0.6)
	w._physics_process(0.3)
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is Enemy).size()).is_equal(0)  # 아직
	w._physics_process(0.31)
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is Enemy).size()).is_equal(1)  # 같은 때 나옴
	feel.spawn_warn_on = true
	sp.warn_spawn(SOLDIER, Vector2(200, 0), false, 0.0)
	var w2: SpawnWarning = sp.get_children().filter(func(c: Node) -> bool: return c is SpawnWarning and c != w)[0]
	assert_bool(w2.visible).is_true()  # 켜면 예전 먹 번짐
	feel.spawn_warn_on = false
