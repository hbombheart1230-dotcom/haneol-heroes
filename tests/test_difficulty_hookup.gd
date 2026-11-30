extends GdUnitTestSuite
## 고른 난이도 → 우두머리 뽑기·지옥 단계(BossDraw), 적 성질(EnemyData.active_traits), 중간 우두머리 성질(MidBossTraits) 연결.
## 보통(0)은 지금과 똑같다: 성질 없음, 중간 성질 없음, 우두머리 단계·기술 그대로.

const STAGE_ENEMIES := {
	"waegun_soldier": "hansan_scatter", "waegun_heavy": "hansan_shield",
	"heavy": "manchuria_crescent_guard", "chaser": "manchuria_drive",
	"jurchen_heavy": "gyeongbok_gate_guard", "jurchen_soldier": "gyeongbok_outer_ring",
	"cc_beetle": "chochungdo_roll_shell", "cc_mouse": "chochungdo_burrow",
}

var _old_id: StringName
var _old_path: String


func before_test() -> void:
	_old_id = GameSettings.difficulty_id
	_old_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()


func after_test() -> void:
	GameSettings.difficulty_id = _old_id
	GameSettings.settings_path = _old_path
	DirAccess.remove_absolute(GameSettings.test_path())


func _main(id: StringName) -> Node:
	GameSettings.difficulty_id = id
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	return m


func test_traits_are_off_at_normal_and_on_from_hard() -> void:
	for id in STAGE_ENEMIES:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_array(e.active_traits(0)).override_failure_message(id).is_empty()
		for lv in [1, 2]:
			var list := e.active_traits(lv)
			assert_int(list.size()).override_failure_message(id).is_equal(1)
			assert_str(String(list[0].id)).is_equal(STAGE_ENEMIES[id])


func test_mid_boss_trait_count_follows_level() -> void:
	var pool := MidBossTraitPool.get_default()
	assert_int(pool.count_for(0)).is_equal(0)
	assert_int(pool.count_for(1)).is_equal(1)
	assert_int(pool.count_for(2)).is_equal(2)
	assert_int(pool.count_for(9)).is_equal(2)  # 넘치면 마지막 단계


func test_normal_run_is_unchanged() -> void:
	var m := _main(&"normal")
	var sp: EnemySpawner = m.spawner
	assert_int(sp.difficulty_level).is_equal(0)
	assert_object(sp.mid_traits).is_null()
	var st: StageTheme = m.run_config.stage
	assert_int(sp.boss_data.phases.size()).is_equal(st.boss.phases.size())  # 지옥 단계 안 붙음
	var e := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2.ZERO)
	assert_int(e.difficulty_level).is_equal(0)
	assert_array(e.data.active_traits(e.difficulty_level)).is_empty()
	m.queue_free()


func test_hell_run_turns_everything_on() -> void:
	var m := _main(&"hell")
	var sp: EnemySpawner = m.spawner
	assert_int(sp.difficulty_level).is_equal(2)
	assert_object(sp.mid_traits).is_not_null()
	assert_int(sp.mid_traits.count).is_equal(2)
	var st: StageTheme = m.run_config.stage
	assert_int(sp.boss_data.phases.size()).is_equal(st.boss.phases.size() + 1)  # 지옥 단계 하나 더
	var e := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2.ZERO)
	assert_int(e.difficulty_level).is_equal(2)
	assert_int(e.data.active_traits(e.difficulty_level).size()).is_equal(1)
	var t := sp.spawn_one()  # 때맞춰 나오는 졸병 길에도 단계가 간다
	assert_object(t).is_not_null()
	assert_int(t.difficulty_level).is_equal(2)
	m.queue_free()


func test_hard_run_gives_one_mid_trait_and_no_hell_phase() -> void:
	var m := _main(&"hard")
	var sp: EnemySpawner = m.spawner
	assert_int(sp.mid_traits.count).is_equal(1)
	assert_int(sp.boss_data.phases.size()).is_equal(m.run_config.stage.boss.phases.size())
	m.queue_free()


func test_chochungdo_boss_has_its_draw_pool() -> void:
	var frog := load("res://data/enemies/cc_frog.tres") as EnemyData
	assert_object(frog.boss_feel.draw_pool).is_not_null()
	assert_int(BossDraw.draws_for(frog.boss_feel.draw_pool, 0)).is_equal(0)
	assert_int(BossDraw.draws_for(frog.boss_feel.draw_pool, 1)).is_greater(0)
