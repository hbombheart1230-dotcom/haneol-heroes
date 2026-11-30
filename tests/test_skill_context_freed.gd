extends GdUnitTestSuite
## SkillContext 대상 찾기가 이미 풀린 적을 건너뛴다 (풀린 객체를 as Enemy로 바꾸면 SCRIPT ERROR:
## 판이 끝난 뒤 남은 사임당 풀벌레가 enemies_in_radius를 부르던 것, 시험판 5·6 관련 층 로그 32줄).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func _enemy(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(e)
	e.set_physics_process(false)
	e.global_position = pos
	return e


func _ctx_with_one_freed() -> Array:
	var live := _enemy(Vector2(10, 0))
	var gone := _enemy(Vector2(20, 0))
	var list: Array = [gone, live]
	gone.free()
	var ctx := SkillContext.new()
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return list
	return [ctx, live]


func test_radius_skips_a_freed_enemy() -> void:
	var r := _ctx_with_one_freed()
	var found: Array[Enemy] = (r[0] as SkillContext).enemies_in_radius(Vector2.ZERO, 200.0)
	assert_int(found.size()).is_equal(1)
	assert_object(found[0]).is_same(r[1])
	(r[1] as Enemy).free()


func test_segment_skips_a_freed_enemy() -> void:
	var r := _ctx_with_one_freed()
	var found: Array[Enemy] = (r[0] as SkillContext).enemies_near_segment(Vector2(-50, 0), Vector2(50, 0), 30.0)
	assert_int(found.size()).is_equal(1)
	assert_object(found[0]).is_same(r[1])
	(r[1] as Enemy).free()
