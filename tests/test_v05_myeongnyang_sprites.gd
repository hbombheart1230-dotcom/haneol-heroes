extends GdUnitTestSuite
## 명량 졸개·중간 우두머리의 구운 그림: 적마다 제 그림을 쓰고, 그 급(본)이 쓰는 동작 칸이 다 있다.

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


func test_each_uses_its_own_sheet_with_the_needed_clips() -> void:
	for id: String in BASES:
		var sheet := _enemy(id).sprite_sheet
		assert_str(sheet.resource_path).override_failure_message(id).contains("/sprites/%s/" % id)
		for key in _enemy(BASES[id]).sprite_sheet.anim_names:  # 본이 가진 동작 칸 모두
			assert_bool(sheet.has_anim(key)).override_failure_message("%s %s" % [id, key]).is_true()
