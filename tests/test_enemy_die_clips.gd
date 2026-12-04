extends GdUnitTestSuite
## 비려·여진 졸병도 왜군처럼 날아감·죽음 동작이 있고, 1장 졸병은 쓰러지는 자세를 남긴다 (EnemyData.death_hold).

const LIGHT := ["biryeo_soldier", "biryeo_archer", "jurchen_soldier", "jurchen_archer"]
const OTHERS := ["biryeo_heavy", "jurchen_heavy", "biryeo_elite", "jurchen_elite"]
const GRUNTS := ["chaser", "archer", "heavy", "jurchen_soldier", "jurchen_archer", "jurchen_heavy"]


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
			assert_int(s.textures[i].get_width()).override_failure_message(why).is_equal(s.frame_size * s.frame_counts[i])
			assert_int(s.textures[i].get_height()).override_failure_message(why).is_equal(s.frame_size * s.directions)


func test_first_chapter_grunts_keep_the_fallen_pose() -> void:
	for id in GRUNTS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(d.death_hold).override_failure_message(id).is_equal(0.6)
