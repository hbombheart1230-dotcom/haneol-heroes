extends GdUnitTestSuite
## 비려·여진 졸병도 왜군처럼 날아감·죽음 동작이 있다. 1장 졸병은 처치 때 그대로 날아간다 (death_hold 없음).

const LIGHT := ["biryeo_soldier", "biryeo_archer", "jurchen_soldier", "jurchen_archer"]
const OTHERS := ["biryeo_heavy", "jurchen_heavy", "biryeo_elite", "jurchen_elite"]
const GRUNTS := ["chaser", "archer", "heavy", "jurchen_soldier", "jurchen_archer", "jurchen_heavy"]
const MIDS := ["elite_warrior", "jurchen_elite", "jurchen_bow_captain", "jurchen_horn", "khitan_bow_captain",
	"khitan_shaman"]


func _sheet(id: String) -> SpriteSheetSet:
	return load("res://assets/sprites/%s/%s.tres" % [id, id]) as SpriteSheetSet


func test_sheets_have_die_clips() -> void:
	for id in LIGHT:
		assert_bool(_sheet(id).has_anim("death")).override_failure_message(id).is_true()
		assert_bool(_sheet(id).has_anim("fly")).override_failure_message(id).is_true()
	for id in OTHERS:
		assert_bool(_sheet(id).has_anim("death")).override_failure_message(id).is_true()


func test_every_clip_has_a_texture_of_its_size() -> void:
	for id in LIGHT + OTHERS:
		var s := _sheet(id)
		for i in s.anim_names.size():
			var why := "%s %s" % [id, s.anim_names[i]]
			assert_object(s.textures[i]).override_failure_message(why).is_not_null()
			assert_int(s.textures[i].get_width()).override_failure_message(why).is_equal(s.cell_size(i) * s.frame_counts[i])
			assert_int(s.textures[i].get_height()).override_failure_message(why).is_equal(s.cell_size(i) * s.directions)


func test_first_chapter_grunts_still_fly_when_killed() -> void:  # 사용자: 처치 때 날아가는 맛 유지
	for id in GRUNTS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(d.death_hold).override_failure_message(id).is_less_equal(0.0)
		assert_object(d.boss_feel).override_failure_message(id).is_null()


func test_wide_cells_keep_their_size_per_clip() -> void:
	for id in LIGHT + OTHERS:
		var s := _sheet(id)
		for i in s.anim_names.size():
			assert_int(s.cell_size(i)).override_failure_message("%s %s" % [id, s.anim_names[i]]).is_greater_equal(s.frame_size)


func test_first_chapter_mids_still_fly_too() -> void:  # 시트에 죽음 동작이 생겨도 처치 모습은 그대로
	for id in MIDS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(d.death_hold).override_failure_message(id).is_equal(0.0)
