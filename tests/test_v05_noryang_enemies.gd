extends GdUnitTestSuite
## 노량 졸개·중간 우두머리와 총병 대형: 뼈대의 한산 적 자리에 노량 적을 끼움. 수치는 한산 본 그대로, 그림은 test_v05_noryang_sprites.

const STAGE := preload("res://data/stages/noryang_1598.tres")
const BASES := {
	"noryang_ashigaru": "waegun_soldier",
	"noryang_assassin": "waegun_soldier",
	"noryang_gunner": "waegun_gunner",
	"noryang_ironclad": "waegun_elite",
	"noryang_ninja": "waegun_gunner_captain",
	"noryang_lantern": "waegun_drummer",
}


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func test_new_enemies_start_from_hansan_numbers() -> void:
	for id: String in BASES:
		var a := _enemy(id)
		var b := _enemy(BASES[id])
		assert_object(a).override_failure_message(id).is_not_null()
		assert_str(String(a.id)).is_equal(id)
		assert_str(a.display_name).override_failure_message(id).is_not_equal(b.display_name)
		assert_int(a.max_hp).override_failure_message(id).is_equal(b.max_hp)
		assert_int(a.xp).override_failure_message(id).is_equal(b.xp)
		assert_bool(a.is_elite).override_failure_message(id).is_equal(b.is_elite)


func test_stage_uses_them() -> void:
	var mids := []
	for e: EnemyData in STAGE.waves.waves[2].elite_group:
		mids.append(String(e.id))
	assert_array(mids).is_equal(["noryang_ironclad", "noryang_ninja", "noryang_lantern"])
	assert_str(String(STAGE.elite.id)).is_equal("noryang_ironclad")
	var ids := []
	for e: EnemyData in STAGE.spawn_table:
		ids.append(String(e.id))
	assert_array(ids).contains(["noryang_ashigaru", "noryang_gunner"])
	for w in STAGE.waves.waves:
		for f: FormationData in w.formations:
			assert_str(String(f.member.id)).is_equal("noryang_gunner")
	assert_str(String(STAGE.waves.call_formation.member.id)).is_equal("noryang_gunner")
