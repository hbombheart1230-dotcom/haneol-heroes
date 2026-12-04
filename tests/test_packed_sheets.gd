extends GdUnitTestSuite
## 빈 여백을 빼고 담은 적 시트 (tools/art/pack_sheets.gd, 끊김 12-04): 조각 둘레 여유가 그 시트를 쓰는 모든 적의 테두리 셰이더가
## 닿는 거리 이상이고, 칸은 AtlasTexture region + margin으로 원래 칸 크기를 그대로 되살린다.


func test_pad_covers_every_enemy_rim_reach() -> void:
	var add := SheetPack.max_affix_add()
	var n := 0
	for d: EnemyData in SheetPack.all_enemies():
		var s := d.sprite_sheet
		if s == null or not s.is_packed():
			continue
		assert_int(s.packed_pad).override_failure_message("%s pad %d < reach %d" % [d.resource_path, s.packed_pad, SheetPack.reach(d, add)]) \
			.is_greater_equal(SheetPack.reach(d, add))
		n += 1
	assert_int(n).is_greater(10)


## 담은 시트의 칸 그림은 원래 칸 크기이고, 담긴 조각은 시트 그림 안에 있다.
func test_packed_cells_keep_their_size_and_stay_inside_the_atlas() -> void:
	for p: String in SheetPack.sheet_files():
		var s := load(p) as SpriteSheetSet
		if not s.is_packed():
			continue
		assert_int(s.cell_sizes.size()).is_equal(s.anim_names.size())
		for i in s.anim_names.size():
			var cell := s.cell_size(i)
			var size := s.texture(i).get_size()
			for d in s.directions:
				for f in s.frame_counts[i]:
					var at := s.frame_texture(s.anim_names[i], d, f)
					assert_that(at.get_size()).override_failure_message(p).is_equal(Vector2(cell, cell))
					assert_bool(Rect2(Vector2.ZERO, size).encloses(at.region)).override_failure_message("%s %d %d %d" % [p, i, d, f]).is_true()


## 격자 시트(담지 않은 것)는 전과 같다.
func test_grid_sheet_still_reads_cells_by_position() -> void:
	var s := load("res://assets/sprites/yi_sun_sin/yi_sun_sin.tres") as SpriteSheetSet
	assert_bool(s.is_packed()).is_false()
	var at := s.frame_texture("idle", 2, 1)
	var c := float(s.cell_size(s.anim_names.find("idle")))
	assert_that(at.region).is_equal(Rect2(c, 2 * c, c, c))
