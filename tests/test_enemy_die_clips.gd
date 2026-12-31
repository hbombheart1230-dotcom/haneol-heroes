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
			assert_object(s.texture(i)).override_failure_message(why).is_not_null()
			if s.is_packed(i):  # 빽빽하게 담은 시트: 칸 그림이 원래 칸 크기 (test_packed_sheets)
				assert_that(s.frame_texture(s.anim_names[i], 0, 0).get_size()).override_failure_message(why).is_equal(Vector2.ONE * s.cell_size(i))
				continue
			assert_int(s.texture(i).get_width()).override_failure_message(why).is_equal(s.cell_size(i) * s.frame_counts[i])
			assert_int(s.texture(i).get_height()).override_failure_message(why).is_equal(s.cell_size(i) * s.directions)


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


## 죽는 그림은 거의 다 앞뒤가 반대로 구워졌다 → 시트가 반 바퀴 옆 줄을 준다 (row_shifts, 38). 바르게 구운 셋은 그대로.
## 새 시트의 death를 구울 때 돌리지 않았으면 RIGHT에 적는다. 두 번 돌리지 않게 방패병·졸병 넘어짐의 더 돌릴 칸은 0.
func test_death_rows_face_the_way_the_body_stood() -> void:
	const RIGHT := ["fg_hound", "manchuria_ring_rider", "yodong_ring_rider"]
	const IDLE := {"fg_rider": 1}  # 여진 기마: 서기·맞음도 45° 틀어져 구워져 시트가 되돌린다 (달리기 줄이 기준, 39)
	var seen := {}
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.trim_suffix(".remap").ends_with(".tres") else null
		if d == null or d.sprite_sheet == null or not d.sprite_sheet.has_anim("death") or ResourceLoader.exists("res://data/live3d/%s.tres" % d.id):
			continue
		var s := d.sprite_sheet
		var name := s.resource_path.get_file().get_basename()
		seen[name] = true
		var i := s.anim_names.find("death")
		assert_int(posmod(s.row(i, 2) - 2, s.directions)).override_failure_message(name).is_equal(0 if name in RIGHT else 4)
		assert_int(s.row(s.anim_names.find("idle"), 2)).override_failure_message(name).is_equal(IDLE.get(name, 2))
	assert_int(seen.size()).is_greater(50)
	assert_int(ShieldMarch.DATA.fall_turn).is_equal(0)
	assert_int(FallPoseData.get_default().turn).is_equal(0)
