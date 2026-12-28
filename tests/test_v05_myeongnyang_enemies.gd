extends GdUnitTestSuite
## 명량 졸개·중간 우두머리 (2026-12-03): 뼈대의 한산 적 자리에 명량 적을 끼움. 수치는 한산 본 그대로, 그림은 아직 임시.

const STAGE := preload("res://data/stages/myeongnyang_1597.tres")
const BASES := {
	"myeong_ashigaru": "waegun_soldier",
	"myeong_skull_ninja": "waegun_soldier",
	"myeong_dark_ninja": "waegun_soldier",
	"myeong_inferno": "waegun_elite",
	"myeong_shadow": "waegun_gunner_captain",
	"myeong_ronin": "waegun_drummer",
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
		assert_float(a.move_speed).override_failure_message(id).is_equal(b.move_speed)
		assert_bool(a.is_elite).override_failure_message(id).is_equal(b.is_elite)


func test_stage_uses_them() -> void:
	var mids := []
	for e: EnemyData in STAGE.waves.waves[FoeHuntPlan.mid_wave(STAGE.waves)].elite_group:
		mids.append(String(e.id))
	assert_array(mids).is_equal(["myeong_inferno", "myeong_shadow", "my_vice_admiral"])  # 12-08 승급: 한산 우두머리 사본 왜 수군 부장이 삿갓 낭인 자리
	assert_str(String(STAGE.elite.id)).is_equal("myeong_inferno")
	assert_str(String(STAGE.spawn_table[0].id)).is_equal("myeong_ashigaru")
	var seen := {}
	for w in STAGE.waves.waves:
		for e: EnemyData in w.enemies:
			seen[String(e.id)] = true
	for id in ["myeong_ashigaru", "myeong_skull_ninja", "myeong_dark_ninja"]:
		assert_bool(seen.has(id)).override_failure_message(id).is_true()


## 마릿수·대형 자리는 뼈대(한산 본) 그대로.
func test_wave_sizes_are_unchanged() -> void:
	var sizes := []
	for w in STAGE.waves.waves:
		sizes.append(w.enemies.size())
	var hansan := load("res://data/stages/hansan_1592.tres") as StageTheme
	var base := []
	for w in hansan.waves.waves:
		base.append(w.enemies.size())
	assert_array(sizes).is_equal(base)
