extends GdUnitTestSuite
## 빌려 쓰는 졸병의 그 나라 그림 (EnemySkin): 그림·사격 모양만 바뀌고 수치·id는 그대로. 예고 배율은 전장 값.

const BORROWED := {"yodong_402": "biryeo_", "four_garrisons_1443": "jurchen_"}
const WA := ["waegun_soldier", "waegun_gunner", "waegun_heavy", "waegun_elite", "waegun_captain", "waegun_drummer",
	"waegun_gunner_captain"]


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _data(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func test_borrowed_stages_dress_every_wa_grunt() -> void:
	for stage in BORROWED:
		var skins := _stage(stage).enemy_skins
		for id in WA:
			var d := _data(id)
			var e := EnemySkin.dress(d, skins)
			var why := "%s %s" % [stage, id]
			assert_str(e.sprite_sheet.resource_path).override_failure_message(why).contains(BORROWED[stage])
			assert_str(String(e.id)).is_equal(id)
			assert_int(e.max_hp).is_equal(d.max_hp)
			assert_float(e.move_speed).is_equal(d.move_speed)
			assert_str(e.display_name).override_failure_message(why).not_contains("왜")
			if d.attack:
				assert_int(e.attack.damage).is_equal(d.attack.damage)
				assert_float(e.attack.windup).is_equal(d.attack.windup)
			for anim in ["idle", "run", "attack", "hit"]:
				assert_bool(e.sprite_sheet.has_anim(anim)).override_failure_message("%s %s" % [why, anim]).is_true()


func test_gunner_shoots_arrows_not_musket_balls_and_source_untouched() -> void:
	var d := _data("waegun_gunner")
	var skins := _stage("yodong_402").enemy_skins
	var e := EnemySkin.dress(d, skins)
	assert_object(e.attack.shot_look).is_equal(_data("archer").attack.shot_look)
	assert_object(d.attack.shot_look).is_not_null()
	assert_str(d.sprite_sheet.resource_path).contains("waegun_")
	assert_object(EnemySkin.dress(d, skins)).is_same(e)


func test_stages_without_skins_keep_the_data() -> void:
	var d := _data("waegun_soldier")
	for stage in ["hansan_1592", "silla_relief_400", "tsushima_1419"]:
		assert_object(EnemySkin.dress(d, _stage(stage).enemy_skins)).is_same(d)


func test_telegraph_mults_only_where_set() -> void:
	assert_float(_stage("tsushima_1419").telegraph_fill_mult).is_greater(1.0)
	assert_float(_stage("mukpodo_garden").telegraph_line_mult).is_greater(1.0)
	assert_float(_stage("hansan_1592").telegraph_fill_mult).is_equal(1.0)
	assert_float(_stage("hansan_1592").telegraph_line_mult).is_equal(1.0)


func test_mantis_boss_wears_its_own_sheet() -> void:
	var s := _data("chochungdo2_mantis").sprite_sheet
	for t in s.textures:
		assert_str(t.resource_path).contains("cc2_mantis/")
	assert_bool(s.has_anim("attack2")).is_true()
