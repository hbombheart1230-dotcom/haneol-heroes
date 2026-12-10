extends GdUnitTestSuite
## 적 성질(흩어짐·에돌기)의 좌우는 버릇 씨앗(Enemy._seed_id: ai_seed, 없으면 인스턴스 id)으로 정한다.
## 인스턴스 id로 정하면 같은 씨앗 시뮬을 한 프로세스에서 두 번 돌릴 때 좌우가 갈렸다 (test_stage_sim same_seed, 보통 물결 5·6 성질이
## 켜진 273cde8c부터, 2026-12-01 Actions 반 나누기). 게임은 ai_seed가 없어 예전처럼 인스턴스 id.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CHASER := preload("res://data/enemies/chaser.tres")
const DRIVE := preload("res://data/enemies/traits/manchuria_drive.tres")


func _foe(seed_id: int, hero: Node2D) -> Enemy:
	var d := CHASER.duplicate() as EnemyData
	var t := DRIVE.duplicate() as EnemyTraitData
	t.min_level = 1
	d.traits = [t]
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.ai_seed = seed_id
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.difficulty_level = 1
	e.target = hero
	e.global_position = Vector2(0, 300)  # 에돌기는 영웅이 flank_range(180)보다 멀 때
	return e


func test_side_follows_seed_not_instance_id() -> void:
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	var chase := Vector2(0, -1)
	var a := EnemyTraits.adjust(_foe(2, hero), chase)
	var b := EnemyTraits.adjust(_foe(2, hero), chase)  # 같은 씨앗, 다른 인스턴스
	var c := EnemyTraits.adjust(_foe(3, hero), chase)
	assert_vector(a).is_equal_approx(b, Vector2(0.0001, 0.0001))
	assert_float(signf(a.x)).is_equal(-signf(c.x))  # 짝·홀 씨앗은 반대쪽으로 돈다
	assert_float(absf(a.x)).is_greater(0.0)
