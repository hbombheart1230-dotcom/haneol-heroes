extends GdUnitTestSuite
## 새로 나온 적 접촉 피해 유예 (SpawnGrace, 사용자 0.4.4 "바닥 몹 예고 없앰" 뒤 바로 옆 등장 보호):
## 접촉 피해가 있는 적(중간 우두머리 장)은 나온 뒤 spawn_contact_grace초 동안 0, 그 뒤 원래 값. 접촉 피해 0인 적은 손대지 않음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAIN := preload("res://data/enemies/waegun_captain.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func _spawner() -> EnemySpawner:
	var target := Node2D.new()
	add_child(auto_free(target))
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = target
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	return sp


func test_new_captain_does_no_contact_damage_for_the_grace_then_does() -> void:
	var grace := Feedback.feel_data().spawn_contact_grace
	assert_float(grace).is_equal_approx(0.5, 0.001)
	assert_int(CAPTAIN.contact_damage).is_greater(0)
	var sp := _spawner()
	var e := sp.spawn_at(CAPTAIN, Vector2(40, 0))
	e.set_physics_process(false)
	assert_int(e.contact_damage).is_equal(0)  # 막 나옴: 몸에 닿아도 피해 없음
	assert_bool(SpawnGrace.holding(sp, e)).is_true()
	SpawnGrace.tick(sp, grace * 0.6)
	assert_int(e.contact_damage).is_equal(0)
	SpawnGrace.tick(sp, grace * 0.5)
	assert_int(e.contact_damage).is_equal(CAPTAIN.contact_damage)  # 유예 끝: 원래 피해
	assert_bool(SpawnGrace.holding(sp, e)).is_false()


func test_contactless_enemies_and_freed_enemies_are_left_alone() -> void:
	var sp := _spawner()
	var s := sp.spawn_at(SOLDIER, Vector2(40, 0))
	s.set_physics_process(false)
	assert_int(s.contact_damage).is_equal(SOLDIER.contact_damage)  # 0 그대로 (목록에 안 들어감)
	assert_bool(SpawnGrace.holding(sp, s)).is_false()
	var c := sp.spawn_at(CAPTAIN, Vector2(80, 0))
	c.free()  # 유예 중 사라짐
	SpawnGrace.tick(sp, 1.0)  # 오류 없이 목록에서 빠짐
	assert_array(sp.get_meta(SpawnGrace.META, [])).is_empty()


func test_grace_is_written_in_the_tres() -> void:
	var txt := FileAccess.get_file_as_string("res://data/feel/combat_feel.tres")
	assert_bool(txt.contains("spawn_contact_grace =")).is_true()


## Codex 3fdb5715: 생성기를 끈 뒤(물결 끝·우두머리 단계)에도 유예는 풀린다 — 끄기 직전에 나온 장이 피해 0으로 남지 않게 (실제 tick).
func test_grace_runs_out_even_when_the_spawner_is_switched_off() -> void:
	var sp := _spawner()
	var e := sp.spawn_at(CAPTAIN, Vector2(40, 0))
	e.set_physics_process(false)
	assert_int(e.contact_damage).is_equal(0)
	sp.active = false
	sp.tick(Feedback.feel_data().spawn_contact_grace + 0.05)
	assert_int(e.contact_damage).is_equal(CAPTAIN.contact_damage)
	assert_array(sp.get_meta(SpawnGrace.META, [])).is_empty()  # 그 자리에서 줄어든 같은 목록
