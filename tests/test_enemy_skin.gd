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


## EnemySetup이 실제로 쓰는 공격들 (behaviour가 data보다 먼저, patterns와 이어치기까지) 모두.
func _used_attacks(d: EnemyData) -> Array:
	var beh := d.behaviour
	var out: Array = (beh.patterns if beh and not beh.patterns.is_empty() else d.patterns).duplicate()
	if out.is_empty():
		var one: EnemyAttackData = beh.attack if beh and beh.attack else d.attack
		if one:
			out = [one]
	var i := 0
	while i < out.size() and i < 20:
		if out[i].follow_up and not out.has(out[i].follow_up):
			out.append(out[i].follow_up)
		i += 1
	return out


func test_borrowed_shooters_use_no_musket() -> void:
	for stage in BORROWED:
		var skins := _stage(stage).enemy_skins
		for id in ["waegun_gunner", "waegun_gunner_captain"]:
			var d := _data(id)
			var before := _used_attacks(d)
			var after := _used_attacks(EnemySkin.dress(d, skins))
			assert_int(after.size()).is_equal(before.size())
			assert_int(after.size()).is_greater(0)
			for k in after.size():
				var a: EnemyAttackData = after[k]
				var why := "%s %s %d" % [stage, id, k]
				assert_str(String(a.strike_sfx)).override_failure_message(why).is_not_equal("e_gun")
				assert_str(String(a.windup_sfx)).override_failure_message(why).is_not_equal("e_gun_windup")
				var ball := a.shot_look.resource_path if a.shot_look else ""
				assert_str(ball).override_failure_message(why).not_contains("musket")
				assert_int(a.damage).is_equal(before[k].damage)
				assert_float(a.windup).is_equal(before[k].windup)
			var src: String = before[0].shot_look.resource_path  # 원래 자료는 그대로
			assert_str(src).contains("musket")


func test_copies_are_cached_only_for_file_data() -> void:
	var skins := _stage("yodong_402").enemy_skins
	var d := _data("waegun_soldier")
	assert_object(EnemySkin.dress(d, skins)).is_same(EnemySkin.dress(d, skins))
	var temp := d.duplicate() as EnemyData  # 난이도·성질 사본처럼 경로 없는 것
	var one := EnemySkin.dress(temp, skins)
	assert_object(EnemySkin.dress(temp, skins)).is_not_same(one)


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
