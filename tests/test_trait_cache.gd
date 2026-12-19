extends GdUnitTestSuite
## 켜진 성질 목록은 적마다 담아 두고 조건이 같으면 다시 쓴다 (EnemyTraits.active). 매 물리 틀 새 목록을 만들던 것이
## S20 지옥 무리에서 적 하나 물리의 ~4% (끊김 12-07). 조건(난이도·물결·모드·성질 배열)이 바뀌면 곧바로 다시 고른다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CHASER := preload("res://data/enemies/chaser.tres")
const DRIVE := preload("res://data/enemies/traits/manchuria_drive.tres")


func _foe(min_level: int) -> Enemy:
	var d := CHASER.duplicate() as EnemyData
	var t := DRIVE.duplicate() as EnemyTraitData
	t.min_level = min_level
	d.traits = [t]
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_same_conditions_reuse_the_list() -> void:
	var e := _foe(1)
	e.difficulty_level = 1
	var a := EnemyTraits.active(e)
	assert_int(a.size()).is_equal(1)
	assert_bool(is_same(EnemyTraits.active(e), a)).is_true()


func test_level_wave_mode_change_repicks() -> void:
	var e := _foe(2)
	e.difficulty_level = 1
	assert_array(EnemyTraits.active(e)).is_empty()
	e.difficulty_level = 2
	assert_int(EnemyTraits.active(e).size()).is_equal(1)  # 난이도 오름 → 켜짐
	var hell := DRIVE.duplicate() as EnemyTraitData
	hell.min_level = 0
	hell.min_mode = DifficultyGate.HELL  # 예전 hell_only
	e.data.traits.append(hell)  # 같은 배열에 덧붙임 (길이로 잡는다)
	assert_int(EnemyTraits.active(e).size()).is_equal(1)  # 지옥 아님
	e.difficulty_mode = 2
	assert_int(EnemyTraits.active(e).size()).is_equal(2)


func test_new_trait_arrays_repick() -> void:
	var e := _foe(0)
	assert_int(EnemyTraits.active(e).size()).is_equal(1)
	e.data.traits = []  # 다른 배열로 바꿈
	assert_array(EnemyTraits.active(e)).is_empty()
	var st := DRIVE.duplicate() as EnemyTraitData
	st.min_level = 0
	e.stage_traits = [st]  # 전장 성질
	assert_int(EnemyTraits.active(e).size()).is_equal(1)
	e.wave_number = 3
	assert_int(EnemyTraits.active(e).size()).is_equal(1)
